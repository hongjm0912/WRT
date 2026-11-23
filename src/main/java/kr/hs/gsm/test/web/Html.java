package kr.hs.gsm.test.web;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

/**
 * 화면 출력 도우미 - JSP 와 UI 컴포넌트(WEB-INF/tags/ui)에서 같이 사용 (담당: 김지유)
 */
public class Html {

	private Html() {}

	//HTML 출력용 escape
	public static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}

	//URL 파라미터 값
	public static String enc(Object value) {
		return value == null ? "" : URLEncoder.encode(value.toString(), StandardCharsets.UTF_8);
	}

	//이름 첫 글자 (아바타)
	public static String initial(String name) {
		return name == null || name.isBlank() ? "?" : name.trim().substring(0, 1);
	}

	//상태 코드 → 한글
	public static String statusName(String status) {
		if("DRAFT".equals(status)) return "임시저장";
		if("SUBMITTED".equals(status)) return "승인 대기";
		if("APPROVED".equals(status)) return "승인";
		if("REJECTED".equals(status)) return "반려";
		return status;
	}

	//상태 코드 → 배지 색
	public static String statusTone(String status) {
		if("APPROVED".equals(status)) return "success";
		if("REJECTED".equals(status)) return "danger";
		if("SUBMITTED".equals(status)) return "warning";
		return "neutral";
	}

	//학기 표기 2026-2 → "2026년 2학기"
	public static String semesterName(String semester) {
		return semester.substring(0, 4) + "년 " + semester.substring(5) + "학기";
	}

	//비율 % (소수 첫째 자리)
	public static double percent(int part, int whole) {
		return whole == 0 ? 0 : Math.round(part * 1000.0 / whole) / 10.0;
	}

}//class
