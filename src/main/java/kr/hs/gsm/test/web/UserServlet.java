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
import kr.hs.gsm.test.UserCsvParser;
import kr.hs.gsm.test.UserDAO;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.api.ApiServlet;

/**
 * 명단 설정 (교사) - teacher/settings.jsp 의 [명단 업로드] 폼 (담당: 김지유)
 *   POST /user/import        CSV 업로드 → users 일괄 INSERT → 명단 설정 화면으로 돌아감
 *   GET  /user/template.csv  업로드 양식 다운로드
 *   결과 메시지는 세션 importMsg / importErrors 에 잠깐 담고, settings.jsp 가 한 번 보여 준 뒤 지운다.
 */
@WebServlet(urlPatterns = {"/user/import", "/user/template.csv"})
@MultipartConfig(maxFileSize = 5 * 1024 * 1024, maxRequestSize = 6 * 1024 * 1024)
public class UserServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	public static final String MSG = "importMsg";
	public static final String ERRORS = "importErrors";

	//양식 다운로드
	@Override
	protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		if(teacher(request) == null) {
			response.sendError(403, "교사만 사용할 수 있습니다.");
			return;
		}
		if(!"/user/template.csv".equals(request.getServletPath())) {
			response.sendError(405, "명단 업로드는 POST 로 보내세요.");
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
				int imported = new UserDAO().importUsers(csv.getUsers());
				msg = imported > 0 ? imported + "명을 등록했습니다."
						: "이미 등록된 이메일이 있어 하나도 등록하지 않았습니다.";
			}
		}
		flash(session, msg, errors);
		response.sendRedirect(back);
	}//doPost()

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
