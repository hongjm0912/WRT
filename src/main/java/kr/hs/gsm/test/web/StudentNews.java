package kr.hs.gsm.test.web;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

import kr.hs.gsm.test.VolunteerDTO;

/**
 * 학생 홈의 "새 소식": 마지막으로 확인한 뒤에 승인·반려된 기록 - 담당: 류수연
 * 확인한 시각은 쿠키에 저장한다 (쿠키에는 공백을 넣을 수 없어 날짜와 시각 사이를 T 로 바꿈).
 */
public class StudentNews {

	private static final int DEFAULT_DAYS = 14;	//확인한 적이 없으면 최근 2주만

	private StudentNews() {}

	//쿠키 값 → 비교용 문자열. 값이 없거나 형식이 이상하면 최근 2주 기준
	public static String seenFrom(String cookieValue, LocalDateTime now) {
		if(cookieValue != null && cookieValue.matches("\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}")) {
			return cookieValue.replace('T', ' ');
		}
		return now.minusDays(DEFAULT_DAYS).format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
	}

	//seen 뒤에 처리된 승인·반려 기록 (최근 처리 순)
	public static List<VolunteerDTO> since(List<VolunteerDTO> records, String seen) {
		List<VolunteerDTO> news = new ArrayList<VolunteerDTO>();
		for(VolunteerDTO v : records) {
			boolean decided = "APPROVED".equals(v.getStatus()) || "REJECTED".equals(v.getStatus());
			if(decided && v.getReviewedAt() != null && v.getReviewedAt().compareTo(seen) > 0) news.add(v);
		}
		news.sort(Comparator.comparing(VolunteerDTO::getReviewedAt).reversed());
		return news;
	}

	//"모두 확인" 을 눌렀을 때 저장할 쿠키 값 (가장 최근 처리 시각). 소식이 없으면 null
	public static String cookieValue(List<VolunteerDTO> news) {
		if(news.isEmpty() || news.get(0).getReviewedAt().length() < 19) return null;
		return news.get(0).getReviewedAt().substring(0, 19).replace(' ', 'T');
	}

}//class
