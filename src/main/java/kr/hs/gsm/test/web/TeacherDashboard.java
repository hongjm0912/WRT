package kr.hs.gsm.test.web;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import kr.hs.gsm.test.StudentSummaryDTO;
import kr.hs.gsm.test.VolunteerDTO;

/**
 * 교사 홈에 보여 줄 숫자 계산 (DB 를 쓰지 않는 순수 계산이라 따로 시험할 수 있음) - 담당: 류수연
 */
public class TeacherDashboard {

	private static final int LIST_SIZE = 5;

	//반별 평균 달성률 한 줄
	public static class ClassRow {
		private final String label;
		private int students;
		private double rateSum;

		ClassRow(String label) { this.label = label; }
		public String getLabel() { return label; }
		public int getStudents() { return students; }
		//평균 달성률 % (소수 첫째 자리, 학생마다 100%까지만 반영)
		public double getRate() { return students == 0 ? 0 : Math.round(rateSum / students * 10) / 10.0; }
	}

	private int pendingCount;
	private long oldestPendingDays = -1;	//대기 건이 없으면 -1
	private int weekCount;
	private int studentCount;
	private int achievedCount;
	private int lowCount;
	private final List<ClassRow> classes = new ArrayList<ClassRow>();
	private final List<StudentSummaryDTO> lowest = new ArrayList<StudentSummaryDTO>();
	private final List<VolunteerDTO> recent = new ArrayList<VolunteerDTO>();

	//students: 이번 학기 학생별 승인 시간, records: 전체 봉사 기록, today: 오늘
	public static TeacherDashboard of(List<StudentSummaryDTO> students, List<VolunteerDTO> records, LocalDate today) {
		TeacherDashboard d = new TeacherDashboard();
		int goal = ExportServlet.VOLUNTEER_GOAL_MINUTES;

		Map<String, ClassRow> byClass = new LinkedHashMap<String, ClassRow>();
		List<StudentSummaryDTO> sorted = new ArrayList<StudentSummaryDTO>(students);
		sorted.sort(Comparator.comparing((StudentSummaryDTO s) -> nz(s.getGrade())).thenComparing(s -> nz(s.getClassNo())));
		for(StudentSummaryDTO s : sorted) {
			d.studentCount++;
			if(s.getVolunteerMinutes() >= goal) d.achievedCount++;
			if(s.getVolunteerMinutes() < goal / 2) d.lowCount++;
			String label = s.getGrade() == null || s.getClassNo() == null ? "반 정보 없음" : s.getGrade() + "학년 " + s.getClassNo() + "반";
			ClassRow row = byClass.computeIfAbsent(label, ClassRow::new);
			row.students++;
			row.rateSum += Math.min(s.getVolunteerMinutes() * 100.0 / goal, 100);
		}
		d.classes.addAll(byClass.values());

		sorted.sort(Comparator.comparingInt(StudentSummaryDTO::getVolunteerMinutes));
		for(StudentSummaryDTO s : sorted) {
			if(s.getVolunteerMinutes() < goal && d.lowest.size() < LIST_SIZE) d.lowest.add(s);
		}

		LocalDate monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
		List<VolunteerDTO> pending = new ArrayList<VolunteerDTO>();
		for(VolunteerDTO v : records) {
			LocalDate created = date(v.getCreatedAt());
			if(created != null && !created.isBefore(monday) && !"DRAFT".equals(v.getStatus())) d.weekCount++;
			if("SUBMITTED".equals(v.getStatus())) {
				pending.add(v);
				if(created != null) d.oldestPendingDays = Math.max(d.oldestPendingDays, ChronoUnit.DAYS.between(created, today));
			}
		}
		d.pendingCount = pending.size();
		pending.sort(Comparator.comparing((VolunteerDTO v) -> v.getCreatedAt() == null ? "" : v.getCreatedAt()).reversed());
		d.recent.addAll(pending.subList(0, Math.min(LIST_SIZE, pending.size())));
		return d;
	}//of()

	private static int nz(Integer n) {
		return n == null ? Integer.MAX_VALUE : n;
	}

	//"2026-12-11 10:20:30" → 날짜 (형식이 다르면 null)
	private static LocalDate date(String timestamp) {
		if(timestamp == null || timestamp.length() < 10) return null;
		try {
			return LocalDate.parse(timestamp.substring(0, 10));
		} catch (Exception e) {
			return null;
		}
	}

	public int getPendingCount() { return pendingCount; }
	public long getOldestPendingDays() { return oldestPendingDays; }
	public int getWeekCount() { return weekCount; }
	public int getStudentCount() { return studentCount; }
	public int getAchievedCount() { return achievedCount; }
	public int getLowCount() { return lowCount; }
	public List<ClassRow> getClasses() { return classes; }
	public List<StudentSummaryDTO> getLowest() { return lowest; }
	public List<VolunteerDTO> getRecent() { return recent; }

}//class
