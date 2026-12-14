package kr.hs.gsm.test.web;

import java.io.IOException;
import java.time.YearMonth;
import java.util.ArrayList;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import kr.hs.gsm.test.StudentSummaryDTO;
import kr.hs.gsm.test.UserDAO;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.VolunteerDAO;
import kr.hs.gsm.test.VolunteerSearchDTO;
import kr.hs.gsm.test.api.ApiServlet;

/**
 * 역할별 홈·현황 화면 - DAO 로 데이터를 조회해서 request 에 담고 JSP 로 forward
 *   GET /teacher/status   → teacher/classStatus.jsp  반·학년 현황 (기능 4, 담당: 김지유)
 *   GET /teacher/settings → teacher/settings.jsp     명단 설정     (담당: 김지유)
 *   GET /teacher/home     → teacher/home.jsp         교사 홈       (담당: 류수연)
 */
@WebServlet(urlPatterns = {"/teacher/status", "/teacher/settings", "/teacher/home"})
public class HomeServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	@Override
	protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		request.setCharacterEncoding("UTF-8");

		//① 교사만
		HttpSession session = request.getSession(false);
		UserDTO user = session == null ? null : (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
		if(user == null || !ApiServlet.ROLE_TEACHER.equals(user.getRole())) {
			response.sendRedirect(request.getContextPath() + "/login.jsp");
			return;
		}

		//② 파라미터 (공통: 학년·반)
		Integer grade = intParam(request, "grade");
		Integer classNo = intParam(request, "classNo");
		request.setAttribute("grade", grade);
		request.setAttribute("classNo", classNo);
		UserDAO dao = new UserDAO();

		if("/teacher/status".equals(request.getServletPath())) {
			//③-1 반·학년 현황: 학기(기본 현재 학기), 정렬(number / volunteer / volunteerAsc)
			String semester = request.getParameter("semester");
			if(semester == null || !semester.matches("\\d{4}-[12]")) semester = ExportServlet.currentSemester();
			String sort = request.getParameter("sort");
			if(!"volunteer".equals(sort) && !"volunteerAsc".equals(sort)) sort = "number";

			ArrayList<StudentSummaryDTO> list = dao.getClassStatus(grade, classNo, semester, sort);
			request.setAttribute("semester", semester);
			request.setAttribute("sort", sort);
			request.setAttribute("list", list);

			//③-1-1 학생 상세 패널 (?student=ID): 그 학기 봉사 기록 전체 (상태 무관, 최신순)
			Integer studentId = intParam(request, "student");
			if(studentId != null) {
				StudentSummaryDTO detail = null;
				for(StudentSummaryDTO s : list) {
					if(s.getStudentId() == studentId) detail = s;
				}
				if(detail != null) {
					int year = Integer.parseInt(semester.substring(0, 4));
					boolean first = semester.endsWith("-1");
					VolunteerSearchDTO search = new VolunteerSearchDTO();
					search.setStudentId(detail.getStudentId());
					search.setFrom(first ? year + "-03-01" : year + "-09-01");
					search.setTo(first ? year + "-08-31" : YearMonth.of(year + 1, 2).atEndOfMonth().toString());
					request.setAttribute("detail", detail);
					request.setAttribute("detailRecords", new VolunteerDAO().getVolunteerList(search));
				}
			}
			request.getRequestDispatcher("/teacher/classStatus.jsp").forward(request, response);
		} else if("/teacher/home".equals(request.getServletPath())) {
			//③-3 교사 홈: 이번 학기 학생별 시간 + 전체 봉사 기록을 모아 요약
			String semester = ExportServlet.currentSemester();
			request.setAttribute("semester", semester);
			request.setAttribute("dashboard", TeacherDashboard.of(
					dao.getClassStatus(null, null, semester, "number"),
					new VolunteerDAO().getVolunteerList(new VolunteerSearchDTO()),
					java.time.LocalDate.now()));
			request.getRequestDispatcher("/teacher/home.jsp").forward(request, response);
		} else {
			//③-2 명단 설정: 학년·반·검색어로 학생 명단 조회
			String q = request.getParameter("q");
			request.setAttribute("q", q == null ? "" : q.trim());
			request.setAttribute("list", dao.getStudentList(grade, classNo, q));
			request.getRequestDispatcher("/teacher/settings.jsp").forward(request, response);
		}
	}//doGet()

	private Integer intParam(HttpServletRequest request, String name) {
		String value = request.getParameter(name);
		if(value == null || value.isBlank()) return null;
		try {
			return Integer.valueOf(value.trim());
		} catch (NumberFormatException e) {
			return null;
		}
	}

}//class
