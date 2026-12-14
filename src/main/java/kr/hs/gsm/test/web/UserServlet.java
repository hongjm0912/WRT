package kr.hs.gsm.test.web;

import java.io.IOException;
import java.io.PrintWriter;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import kr.hs.gsm.test.CredentialDAO;
import kr.hs.gsm.test.UserCsvParser;
import kr.hs.gsm.test.UserDAO;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.api.ApiServlet;

/**
 * 명단 설정 (교사) - teacher/settings.jsp 의 [명단 업로드] 폼 (담당: 김지유)
 *   POST /user/import        CSV 업로드 → users 일괄 INSERT → 명단 설정 화면으로 돌아감
 *   GET  /user/template.csv  업로드 양식 다운로드
 *   POST /user/save          학생 한 명 추가(id 없음) / 수정(id 있음)
 *   POST /user/delete        학생 한 명 삭제 (봉사 기록이 있으면 막음)
 *   결과 메시지는 세션 importMsg / importErrors 에 잠깐 담고, settings.jsp 가 한 번 보여 준 뒤 지운다.
 */
@WebServlet(urlPatterns = {"/user/import", "/user/template.csv", "/user/reset", "/user/credentials.csv", "/user/credentials/clear", "/user/save", "/user/delete"})
@MultipartConfig(maxFileSize = 5 * 1024 * 1024, maxRequestSize = 6 * 1024 * 1024)
public class UserServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	public static final String MSG = "importMsg";
	public static final String ERRORS = "importErrors";
	public static final String CREDS = "importCreds";	//방금 발급한 임시 비밀번호 목록 {이메일, 이름, 임시 비밀번호} - 내려받거나 숨기면 지움

	//양식 다운로드
	@Override
	protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		if(teacher(request) == null) {
			response.sendError(403, "교사만 사용할 수 있습니다.");
			return;
		}
		String path = request.getServletPath();
		if("/user/credentials/clear".equals(path)) {	//임시 비밀번호 목록 숨기기
			request.getSession().removeAttribute(CREDS);
			response.sendRedirect(request.getContextPath() + "/teacher/settings");
			return;
		}
		if("/user/credentials.csv".equals(path)) {	//임시 비밀번호 목록 내려받기 (내려받으면 목록을 지움)
			@SuppressWarnings("unchecked")
			List<String[]> creds = (List<String[]>) request.getSession().getAttribute(CREDS);
			if(creds == null || creds.isEmpty()) {
				response.sendError(404, "내려받을 임시 비밀번호 목록이 없습니다.");
				return;
			}
			response.setContentType("text/csv; charset=UTF-8");
			response.setHeader("Content-Disposition", "attachment; filename=\"temp_passwords.csv\"; filename*=UTF-8''%EC%9E%84%EC%8B%9C%EB%B9%84%EB%B0%80%EB%B2%88%ED%98%B8.csv");
			response.setHeader("Cache-Control", "no-store");
			PrintWriter w = response.getWriter();
			w.print('﻿');
			w.print("email,name,temp_password\r\n");
			for(String[] c : creds) w.print(csv(c[0]) + "," + csv(c[1]) + "," + csv(c[2]) + "\r\n");
			request.getSession().removeAttribute(CREDS);
			return;
		}
		if(!"/user/template.csv".equals(path)) {
			response.sendError(405, "이 주소는 POST 로 보내세요.");
			return;
		}
		response.setContentType("text/csv; charset=UTF-8");
		response.setHeader("Content-Disposition", "attachment; filename=\"users_template.csv\"");
		PrintWriter out = response.getWriter();
		out.print('﻿');	//엑셀에서 한글이 깨지지 않도록 BOM
		out.print(UserCsvParser.HEADER_LINE + "\r\n");
		out.print("student1@gsm.hs.kr,홍길동,STUDENT,2,2,1\r\n");
		out.print("teacher9@gsm.hs.kr,김선생,TEACHER,,,\r\n");
	}//doGet()

	//CSV 업로드
	@Override
	protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		request.setCharacterEncoding("UTF-8");
		HttpSession session = request.getSession();
		String back = request.getContextPath() + "/teacher/settings";
		if(teacher(request) == null) {
			response.sendRedirect(request.getContextPath() + "/login.jsp");
			return;
		}

		//학생 한 명 추가·수정
		if("/user/save".equals(request.getServletPath())) {
			saveStudent(request, session);
			response.sendRedirect(back);
			return;
		}

		//학생 한 명 삭제
		if("/user/delete".equals(request.getServletPath())) {
			deleteStudent(request, session);
			response.sendRedirect(back);
			return;
		}

		//학생 비밀번호 재설정: 새 임시 비밀번호를 만들어 한 번만 보여 줌
		if("/user/reset".equals(request.getServletPath())) {
			long id = 0;
			try { id = Long.parseLong(request.getParameter("id")); } catch (Exception ignore) {}
			UserDTO target = id == 0 ? null : new UserDAO().getUser(id);
			String temp = target == null ? null : new CredentialDAO().resetPassword(id);
			if(temp == null) {
				flash(session, "비밀번호를 다시 만들지 못했습니다. 학생 계정인지 확인하세요.", new ArrayList<String>());
			} else {
				List<String[]> one = new ArrayList<String[]>();
				one.add(new String[]{target.getEmail(), target.getName(), temp});
				session.setAttribute(CREDS, one);
				flash(session, target.getName() + " 학생의 임시 비밀번호를 새로 만들었습니다.", new ArrayList<String>());
			}
			response.sendRedirect(back);
			return;
		}

		String msg;
		List<String> errors = new ArrayList<String>();
		Part part = null;
		try {
			part = request.getPart("file");
		} catch (IllegalStateException e) {
			msg = "파일은 5MB 이하만 올릴 수 있습니다.";
			flash(session, msg, errors);
			response.sendRedirect(back);
			return;
		}

		if(part == null || part.getSize() == 0) {
			msg = "CSV 파일을 선택하세요.";
		} else if(part.getSubmittedFileName() == null || !part.getSubmittedFileName().toLowerCase(Locale.ROOT).endsWith(".csv")) {
			msg = ".csv 파일만 올릴 수 있습니다. (엑셀에서 \"CSV UTF-8\" 로 저장)";
		} else {
			UserCsvParser csv = UserCsvParser.parse(part.getInputStream());
			if(!csv.isOk()) {
				msg = csv.getFileError() != null ? csv.getFileError() : "형식이 틀린 행이 있어 하나도 등록하지 않았습니다.";
				errors = csv.getErrors();
			} else {
				//등록하면서 사람마다 임시 비밀번호를 만든다 (DB 에는 암호화된 값만 저장)
				java.util.Map<String, String> temps = new java.util.LinkedHashMap<String, String>();
				int imported = new CredentialDAO().importWithPasswords(csv.getUsers(), temps);
				if(imported > 0) {
					List<String[]> creds = new ArrayList<String[]>();
					for(UserDTO u : csv.getUsers()) creds.add(new String[]{u.getEmail(), u.getName(), temps.get(u.getEmail())});
					session.setAttribute(CREDS, creds);
					msg = imported + "명을 등록했습니다.";
				} else {
					msg = "이미 등록된 이메일이 있어 하나도 등록하지 않았습니다.";
				}
			}
		}
		flash(session, msg, errors);
		response.sendRedirect(back);
	}//doPost()

	//학생 추가(id 없음)·수정(id 있음). 검사 규칙은 CSV 업로드와 같다.
	private void saveStudent(HttpServletRequest request, HttpSession session) {
		long id = parseId(request.getParameter("id"));
		UserDTO dto;
		try {
			dto = UserCsvParser.parseStudent(request.getParameter("email"), request.getParameter("name"),
					request.getParameter("grade"), request.getParameter("classNo"), request.getParameter("studentNo"));
		} catch (IllegalArgumentException e) {
			flash(session, "저장하지 못했습니다. " + e.getMessage(), new ArrayList<String>());
			return;
		}
		UserDAO dao = new UserDAO();
		String no = dto.getGrade() + "학년 " + dto.getClassNo() + "반 " + dto.getStudentNo() + "번";
		if(dao.isStudentNoTaken(dto.getGrade(), dto.getClassNo(), dto.getStudentNo(), id)) {
			flash(session, no + "은 이미 다른 학생이 쓰고 있습니다.", new ArrayList<String>());
			return;
		}

		if(id == 0) {	//추가: CSV 업로드와 같은 방법으로 임시 비밀번호를 만들어 등록
			java.util.Map<String, String> temps = new java.util.LinkedHashMap<String, String>();
			List<UserDTO> one = new ArrayList<UserDTO>();
			one.add(dto);
			if(new CredentialDAO().importWithPasswords(one, temps) == 0) {
				flash(session, dto.getEmail() + " 은 이미 등록된 이메일입니다.", new ArrayList<String>());
				return;
			}
			List<String[]> creds = new ArrayList<String[]>();
			creds.add(new String[]{dto.getEmail(), dto.getName(), temps.get(dto.getEmail())});
			session.setAttribute(CREDS, creds);
			flash(session, dto.getName() + " 학생을 등록했습니다.", new ArrayList<String>());
			return;
		}

		dto.setId(id);
		int result = dao.updateStudent(dto);
		if(result == -1) {
			flash(session, dto.getEmail() + " 은 다른 사람이 쓰고 있는 이메일입니다.", new ArrayList<String>());
		} else if(result == 0) {
			flash(session, "수정할 학생을 찾지 못했습니다.", new ArrayList<String>());
		} else {
			flash(session, dto.getName() + " 학생 정보를 수정했습니다.", new ArrayList<String>());
		}
	}//saveStudent()

	//학생 삭제. 봉사 기록이 있으면 기록이 함께 사라지지 않도록 막는다.
	private void deleteStudent(HttpServletRequest request, HttpSession session) {
		long id = parseId(request.getParameter("id"));
		UserDAO dao = new UserDAO();
		UserDTO target = id == 0 ? null : dao.getUser(id);
		if(target == null || !ApiServlet.ROLE_STUDENT.equals(target.getRole())) {
			flash(session, "삭제할 학생을 찾지 못했습니다.", new ArrayList<String>());
			return;
		}
		int records = dao.countVolunteers(id);
		if(records > 0) {
			flash(session, target.getName() + " 학생은 봉사 기록이 " + records + "건 있어 삭제할 수 없습니다. 반·번호가 바뀌었다면 [수정]을 쓰세요.", new ArrayList<String>());
			return;
		}
		int result = dao.deleteStudent(id);
		if(result == 1) {
			flash(session, target.getName() + " 학생을 삭제했습니다.", new ArrayList<String>());
		} else {	//확인한 뒤 그 사이에 기록이 생긴 경우(-1) 등
			flash(session, target.getName() + " 학생을 삭제하지 못했습니다. 봉사 기록이 있는지 확인하세요.", new ArrayList<String>());
		}
	}//deleteStudent()

	private static long parseId(String value) {
		try {
			return value == null || value.isBlank() ? 0 : Long.parseLong(value.trim());
		} catch (NumberFormatException e) {
			return 0;
		}
	}

	//CSV 한 칸 (쉼표·따옴표가 들어 있으면 따옴표로 감쌈)
	private static String csv(String v) {
		if(v == null) return "";
		return v.contains(",") || v.contains("\"") ? "\"" + v.replace("\"", "\"\"") + "\"" : v;
	}

	private void flash(HttpSession session, String msg, List<String> errors) {
		session.setAttribute(MSG, msg);
		session.setAttribute(ERRORS, new ArrayList<String>(errors));
	}

	private UserDTO teacher(HttpServletRequest request) {
		HttpSession session = request.getSession(false);
		UserDTO user = session == null ? null : (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
		return user != null && ApiServlet.ROLE_TEACHER.equals(user.getRole()) ? user : null;
	}

}//class
