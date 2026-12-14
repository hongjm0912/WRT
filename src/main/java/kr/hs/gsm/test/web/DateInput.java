package kr.hs.gsm.test.web;

import java.time.DateTimeException;
import java.time.LocalDate;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 직접 입력한 날짜 읽기 - 학생 봉사 등록, 교사 승인함 기간 검색이 같이 사용
 *   받는 형식: 2007 09 08 / 2007-09-08 / 2007.09.08 / 2007/9/8 / 20070908
 *   구분 기호는 앞뒤가 같아야 하고, 달력에 없는 날짜(2월 30일 등)는 받지 않는다.
 */
public class DateInput {

	private static final Pattern DATE = Pattern.compile("(\\d{4})(?:([ ./-])(\\d{1,2})\\2(\\d{1,2})|(\\d{2})(\\d{2}))");

	//입력 칸의 pattern 속성 (브라우저에서 먼저 확인, 서버 검사와 같은 규칙)
	public static final String HTML_PATTERN = "\\s*\\d{4}(([ .\\/\\-])\\d{1,2}\\2\\d{1,2}|\\d{4})\\s*";

	private DateInput() {}

	//형식이 틀렸거나 없는 날짜면 null
	public static LocalDate parse(String text) {
		if(text == null) return null;
		Matcher m = DATE.matcher(text.strip());
		if(!m.matches()) return null;
		boolean compact = m.group(5) != null;
		try {
			return LocalDate.of(Integer.parseInt(m.group(1)),
					Integer.parseInt(m.group(compact ? 5 : 3)),
					Integer.parseInt(m.group(compact ? 6 : 4)));
		} catch (DateTimeException e) {
			return null;
		}
	}//parse()

}//class
