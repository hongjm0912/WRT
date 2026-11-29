package kr.hs.gsm.test.web;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Duration;
import java.util.Base64;

import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import kr.hs.gsm.test.UserDAO;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.api.ApiServlet;

/**
 * DataGSM OAuth 로그인 (Authorization Code + PKCE) - 담당: 류수연
 *   GET /auth/datagsm           : DataGSM 로그인 화면으로 보냄
 *   GET /auth/datagsm/callback  : code 를 토큰으로 교환 → 내 정보 조회 → users 이메일과 맞으면 세션 로그인
 *
 * 설정 (환경변수 우선, 없으면 web.xml context-param)
 *   DATAGSM_CLIENT_ID, DATAGSM_CLIENT_SECRET(환경변수로만 둘 것), DATAGSM_REDIRECT_URI,
 *   DATAGSM_AUTHORIZE_URL, DATAGSM_TOKEN_URL, DATAGSM_USERINFO_URL
 */
@WebServlet(urlPatterns = {"/auth/datagsm", "/auth/datagsm/callback"})
public class DataGsmAuthServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	private static final String S_STATE = "datagsmState";
	private static final String S_VERIFIER = "datagsmVerifier";
	private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
	private final SecureRandom random = new SecureRandom();

	private String cfg(String name) {
		String v = System.getenv(name);
		if(v == null || v.isBlank()) v = getServletContext().getInitParameter(name);
		return v == null ? "" : v.trim();
	}

	@Override
	protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
		if(req.getRequestURI().endsWith("/callback")) callback(req, resp);
		else start(req, resp);
	}

	private void start(HttpServletRequest req, HttpServletResponse resp) throws IOException {
		if(cfg("DATAGSM_CLIENT_ID").isEmpty()) {
			fail(req, resp, "DataGSM 로그인이 설정되지 않았습니다.");
			return;
		}
		String state = randomString();
		String verifier = randomString() + randomString();
		HttpSession session = req.getSession(true);
		session.setAttribute(S_STATE, state);
		session.setAttribute(S_VERIFIER, verifier);

		String url = cfg("DATAGSM_AUTHORIZE_URL")
				+ "?client_id=" + enc(cfg("DATAGSM_CLIENT_ID"))
				+ "&redirect_uri=" + enc(redirectUri(req))
				+ "&response_type=code"
				+ "&state=" + enc(state)
				+ "&code_challenge=" + enc(challenge(verifier))
				+ "&code_challenge_method=S256";
		resp.sendRedirect(url);
	}//start()

	private void callback(HttpServletRequest req, HttpServletResponse resp) throws IOException {
		HttpSession session = req.getSession(false);
		String state = session == null ? null : (String) session.getAttribute(S_STATE);
		String verifier = session == null ? null : (String) session.getAttribute(S_VERIFIER);
		if(session != null) {
			session.removeAttribute(S_STATE);
			session.removeAttribute(S_VERIFIER);
		}

		String code = req.getParameter("code");
		if(req.getParameter("error") != null || code == null) {
			fail(req, resp, "DataGSM 로그인이 취소되었거나 실패했습니다.");
			return;
		}
		if(state == null || !state.equals(req.getParameter("state"))) {
			fail(req, resp, "잘못된 로그인 요청입니다. 다시 시도하세요.");
			return;
		}

		JsonElement profile;
		String email;
		try {
			String token = exchangeToken(req, code, verifier);
			profile = fetchProfile(token);
			email = find(profile, "email");
		} catch (Exception e) {
			e.printStackTrace();
			String detail = String.valueOf(e.getMessage());
			fail(req, resp, "DataGSM 인증 서버와 통신하지 못했습니다. (" + detail.substring(0, Math.min(200, detail.length())) + ")");
			return;
		}
		if(email == null) {
			fail(req, resp, "DataGSM에서 이메일 정보를 받지 못했습니다.");
			return;
		}

		UserDAO dao = new UserDAO();
		UserDTO user = dao.getUserByEmail(email);
		if(user == null) {
			//처음 로그인하는 학교 계정은 학생으로 자동 등록 (교사 권한은 DB에서 직접 지정)
			String domain = cfg("ALLOWED_DOMAIN");
			if(!domain.isEmpty() && !email.toLowerCase().endsWith("@" + domain.toLowerCase())) {
				fail(req, resp, domain + " 계정으로만 로그인할 수 있습니다.");
				return;
			}
			UserDTO fresh = new UserDTO();
			fresh.setEmail(email);
			fresh.setRole(ApiServlet.ROLE_STUDENT);
			readProfile(profile, fresh, email);
			dao.importUsers(java.util.List.of(fresh));
			user = new UserDAO().getUserByEmail(email);
			if(user == null) {
				fail(req, resp, "계정을 등록하지 못했습니다. 관리자에게 문의하세요.");
				return;
			}
		} else if(ApiServlet.ROLE_STUDENT.equals(user.getRole())) {
			//이미 등록된 학생은 DataGSM 의 학년·반·번호가 바뀌었으면 맞춰 갱신 (진급, 반 변경)
			UserDTO latest = new UserDTO();
			readProfile(profile, latest, email);
			boolean hasClass = latest.getGrade() != null && latest.getClassNo() != null && latest.getStudentNo() != null;
			boolean changed = !java.util.Objects.equals(user.getGrade(), latest.getGrade())
					|| !java.util.Objects.equals(user.getClassNo(), latest.getClassNo())
					|| !java.util.Objects.equals(user.getStudentNo(), latest.getStudentNo());
			if(hasClass && changed && dao.updateStudentProfile(user.getId(), latest)) {
				user = new UserDAO().getUserByEmail(email);
			}
		}

		//세션 고정 공격 방지: 기존 세션을 버리고 새로 발급
		if(session != null) session.invalidate();
		req.getSession(true).setAttribute(ApiServlet.SESSION_USER, user);
		resp.sendRedirect(req.getContextPath() + (ApiServlet.ROLE_TEACHER.equals(user.getRole())
				? "/teacher/volunteerInbox.jsp" : "/student/home.jsp"));
	}//callback()

	//code → access token (JSON 본문)
	private String exchangeToken(HttpServletRequest req, String code, String verifier) throws Exception {
		JsonObject json = new JsonObject();
		json.addProperty("grant_type", "authorization_code");
		json.addProperty("code", code);
		json.addProperty("redirect_uri", redirectUri(req));
		json.addProperty("client_id", cfg("DATAGSM_CLIENT_ID"));
		json.addProperty("client_secret", cfg("DATAGSM_CLIENT_SECRET"));
		if(verifier != null) json.addProperty("code_verifier", verifier);
		HttpRequest request = HttpRequest.newBuilder(URI.create(cfg("DATAGSM_TOKEN_URL")))
				.timeout(Duration.ofSeconds(5))
				.header("Content-Type", "application/json")
				.POST(HttpRequest.BodyPublishers.ofString(json.toString())).build();
		HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
		if(response.statusCode() / 100 != 2) throw new IOException("token " + response.statusCode() + " " + response.body());
		String token = find(JsonParser.parseString(response.body()), "access_token", "accessToken");
		if(token == null) throw new IOException("access token 없음: " + response.body());
		return token;
	}//exchangeToken()

	//DataGSM 응답에서 이름·학년·반·번호 읽기 (필드 이름이 달라도 찾도록 후보를 넓게 잡음, 4자리 학번이면 나눠서 사용)
	private void readProfile(JsonElement profile, UserDTO target, String email) {
		String name = find(profile, "name", "studentName", "userName");
		target.setName(name == null || name.isBlank() ? email.substring(0, email.indexOf('@')) : name);
		target.setGrade(toInt(find(profile, "grade", "studentGrade")));
		target.setClassNo(toInt(find(profile, "classNum", "classNo", "class_no", "classroom", "class")));
		target.setStudentNo(toInt(find(profile, "number", "studentNo", "student_no", "studentNum")));
		Integer code = toInt(find(profile, "studentNumber", "stuNum", "studentCode", "sid"));
		if(code != null && code >= 1000 && code <= 3999 && target.getGrade() == null) {
			target.setGrade(code / 1000);
			target.setClassNo(code / 100 % 10);
			target.setStudentNo(code % 100);
		}
		System.out.println("[DataGSM] " + email + " grade=" + target.getGrade() + " class=" + target.getClassNo() + " no=" + target.getStudentNo());
	}

	private static Integer toInt(String s) {
		if(s == null) return null;
		try { return Integer.valueOf(s.trim()); } catch (NumberFormatException e) { return null; }
	}

	private JsonElement fetchProfile(String token) throws Exception {
		HttpRequest request = HttpRequest.newBuilder(URI.create(cfg("DATAGSM_USERINFO_URL")))
				.timeout(Duration.ofSeconds(5))
				.header("Authorization", "Bearer " + token).GET().build();
		HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
		if(response.statusCode() / 100 != 2) throw new IOException("userinfo " + response.statusCode() + " " + response.body());
		return JsonParser.parseString(response.body());
	}//fetchProfile()

	//JSON 안(중첩 포함)에서 이름이 맞는 첫 문자열 값 찾기 (응답이 {data:{...}} 로 감싸져도 동작)
	private String find(JsonElement e, String... names) {
		if(e == null || !e.isJsonObject()) return null;
		JsonObject o = e.getAsJsonObject();
		for(String n : names) {
			JsonElement v = o.get(n);
			if(v != null && v.isJsonPrimitive()) return v.getAsString();
		}
		for(String key : o.keySet()) {
			String found = find(o.get(key), names);
			if(found != null) return found;
		}
		return null;
	}//find()

	private String redirectUri(HttpServletRequest req) {
		String uri = cfg("DATAGSM_REDIRECT_URI");
		return uri.isEmpty() ? req.getRequestURL().toString().replaceAll("/auth/datagsm.*$", "") + "/auth/datagsm/callback" : uri;
	}

	private void fail(HttpServletRequest req, HttpServletResponse resp, String message) throws IOException {
		resp.sendRedirect(req.getContextPath() + "/login.jsp?error=" + enc(message));
	}

	private String randomString() {
		byte[] b = new byte[32];
		random.nextBytes(b);
		return Base64.getUrlEncoder().withoutPadding().encodeToString(b);
	}

	private String challenge(String verifier) {
		try {
			byte[] digest = MessageDigest.getInstance("SHA-256").digest(verifier.getBytes(StandardCharsets.US_ASCII));
			return Base64.getUrlEncoder().withoutPadding().encodeToString(digest);
		} catch (Exception e) {
			throw new IllegalStateException(e);
		}
	}

	private static String enc(String s) {
		return URLEncoder.encode(s, StandardCharsets.UTF_8);
	}

}//class
