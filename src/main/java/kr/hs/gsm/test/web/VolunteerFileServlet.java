package kr.hs.gsm.test.web;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Locale;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.VolunteerDAO;
import kr.hs.gsm.test.VolunteerDTO;
import kr.hs.gsm.test.VolunteerFileDTO;
import kr.hs.gsm.test.api.ApiServlet;
import kr.hs.gsm.test.api.VolunteerServlet;

/**
 * 증빙 미리보기 - teacher/volunteerInbox.jsp 의 <img>, <iframe> 에서 호출
 *   GET /volunteer/file?id=파일번호   교사 또는 본인 학생만
 */
@WebServlet("/volunteer/file")
public class VolunteerFileServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	@Override
	protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		//① 로그인 확인
		HttpSession session = request.getSession(false);
		UserDTO user = session == null ? null : (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
		if(user == null) {
			response.sendError(401, "로그인이 필요합니다.");
			return;
		}

		//② 파일 조회
		long fileId;
		try {
			fileId = Long.parseLong(request.getParameter("id"));
		} catch (Exception e) {
			response.sendError(400, "id 가 올바르지 않습니다.");
			return;
		}
		VolunteerDAO dao = new VolunteerDAO();
		VolunteerFileDTO file = dao.getFile(fileId);
		if(file == null) {
			response.sendError(404, "파일이 없습니다.");
			return;
		}

		//③ 권한: 교사이거나 봉사 기록의 본인
		if(!ApiServlet.ROLE_TEACHER.equals(user.getRole())) {
			VolunteerDTO v = dao.getVolunteer(file.getVolunteerId());
			if(v == null || v.getStudentId() != user.getId()) {
				response.sendError(403, "본인 기록만 볼 수 있습니다.");
				return;
			}
		}

		//④ 업로드 폴더 밖 경로 차단 후 출력
		Path baseDir = VolunteerServlet.uploadDir(getServletContext());
		//저장 경로는 "volunteers/1/a.pdf"(업로드) 또는 "/upload/volunteers/1/a.pdf"(사양서 예시) 둘 다 업로드 폴더 기준
		String relative = file.getFilePath().replace('\\', '/');
		if(relative.startsWith("/upload/")) relative = relative.substring("/upload/".length());
		while(relative.startsWith("/")) relative = relative.substring(1);
		Path target = baseDir.resolve(relative).normalize();
		if(!target.startsWith(baseDir) || !Files.isRegularFile(target)) {
			response.sendError(404, "파일이 없습니다.");
			return;
		}
		response.setContentType(contentType(file.getFileName()));
		response.setHeader("Content-Disposition", "inline; filename*=UTF-8''"
				+ URLEncoder.encode(file.getFileName(), StandardCharsets.UTF_8).replace("+", "%20"));
		response.setContentLengthLong(Files.size(target));
		Files.copy(target, response.getOutputStream());
	}//doGet()

	private String contentType(String fileName) {
		String name = fileName == null ? "" : fileName.toLowerCase(Locale.ROOT);
		if(name.endsWith(".pdf")) return "application/pdf";
		if(name.endsWith(".png")) return "image/png";
		if(name.endsWith(".jpg") || name.endsWith(".jpeg")) return "image/jpeg";
		return "application/octet-stream";
	}

}//class
