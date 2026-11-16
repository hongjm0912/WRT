package kr.hs.gsm.test.web;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import kr.hs.gsm.test.StudentSummaryDTO;
import kr.hs.gsm.test.UserDAO;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.api.ApiServlet;
import kr.hs.gsm.test.api.XlsxWriter;

/**
 * 반·학년 현황 엑셀 출력 (교사) - teacher/classStatus.jsp 의 [엑셀 출력] 링크
 *   GET /export/classStatus.xlsx?grade=&classNo=&semester=2026-2&sort=number|volunteer|merit|demerit
 */
@WebServlet(name = "ClassStatusExportServlet", urlPatterns = "/export/*")
public class ExportServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	//봉사 기준 시간 20시간 (규칙 4)
	public static final int VOLUNTEER_GOAL_MINUTES = 1200;

	private static final String XLSX = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

	@Override
	protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
		//① 교사 확인
		HttpSession session = request.getSession(false);
		UserDTO user = session == null ? null : (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
		if(user == null) {
			response.sendError(401, "로그인이 필요합니다.");
			return;
		}
		if(!ApiServlet.ROLE_TEACHER.equals(user.getRole())) {
			response.sendError(403, "교사만 사용할 수 있습니다.");
			return;
		}
		if(!"/classStatus.xlsx".equals(request.getPathInfo())) {
			response.sendError(404, "classStatus.xlsx 만 지원합니다.");
			return;
		}

		//② 파라미터
		Integer grade = intParam(request, "grade");
		Integer classNo = intParam(request, "classNo");
		String semester = request.getParameter("semester");
		if(semester == null || semester.isBlank()) semester = currentSemester();
		if(!semester.matches("\\d{4}-[12]")) {
			response.sendError(400, "semester 는 2026-2 형식이어야 합니다.");
			return;
		}
		String sort = request.getParameter("sort");

		//③ DAO 조회 → 엑셀 행
		ArrayList<StudentSummaryDTO> list = new UserDAO().getClassStatus(grade, classNo, semester, sort);
		List<String> headers = Arrays.asList("학년", "반", "번호", "이름", "봉사시간", "봉사(분)", "달성률(%)", "상점", "벌점");
		List<List<Object>> rows = new ArrayList<List<Object>>();
		for(StudentSummaryDTO s : list) {
			rows.add(Arrays.<Object>asList(s.getGrade(), s.getClassNo(), s.getStudentNo(), s.getName(),
					formatMinutes(s.getVolunteerMinutes()), s.getVolunteerMinutes(), rate(s.getVolunteerMinutes()),
					s.getMeritTotal(), s.getDemeritTotal()));
		}

		//④ 다운로드 응답
		String fileName = "반현황_" + semester
				+ (grade != null ? "_" + grade + "학년" : "")
				+ (classNo != null ? (grade != null ? "" : "_") + classNo + "반" : "")
				+ ".xlsx";
		response.setContentType(XLSX);
		response.setHeader("Content-Disposition", "attachment; filename=\"classStatus.xlsx\"; filename*=UTF-8''"
				+ URLEncoder.encode(fileName, StandardCharsets.UTF_8).replace("+", "%20"));
		XlsxWriter.write(response.getOutputStream(), "반현황", headers, rows);
	}//doGet()

	//분 → "12시간 30분"
	public static String formatMinutes(int minutes) {
		int h = minutes / 60, m = minutes % 60;
		if(h == 0) return m + "분";
		return m == 0 ? h + "시간" : h + "시간 " + m + "분";
	}

	//달성률 % (소수 첫째 자리)
	public static double rate(int minutes) {
		return Math.round(minutes * 1000.0 / VOLUNTEER_GOAL_MINUTES) / 10.0;
	}

	//현재 학기 (3~8월 1학기, 9월~다음 해 2월 2학기)
	public static String currentSemester() {
		LocalDate today = LocalDate.now();
		int month = today.getMonthValue();
		if(month >= 3 && month <= 8) return today.getYear() + "-1";
		if(month >= 9) return today.getYear() + "-2";
		return (today.getYear() - 1) + "-2";
	}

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
