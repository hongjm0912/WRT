package kr.hs.gsm.test;

//학생 요약 (GET /students/{id}/summary, GET /me, 반·학년 현황) - 테이블 아님, 집계 결과
public class StudentSummaryDTO {
	private long studentId;
	private String name;
	private int volunteerMinutes;	//승인된 봉사 누적(분)
	private Integer grade;			//학년 (반·학년 현황)
	private Integer classNo;		//반
	private Integer studentNo;		//번호

	public long getStudentId() {
		return studentId;
	}
	public void setStudentId(long studentId) {
		this.studentId = studentId;
	}
	public String getName() {
		return name;
	}
	public void setName(String name) {
		this.name = name;
	}
	public int getVolunteerMinutes() {
		return volunteerMinutes;
	}
	public void setVolunteerMinutes(int volunteerMinutes) {
		this.volunteerMinutes = volunteerMinutes;
	}
	public Integer getGrade() {
		return grade;
	}
	public void setGrade(Integer grade) {
		this.grade = grade;
	}
	public Integer getClassNo() {
		return classNo;
	}
	public void setClassNo(Integer classNo) {
		this.classNo = classNo;
	}
	public Integer getStudentNo() {
		return studentNo;
	}
	public void setStudentNo(Integer studentNo) {
		this.studentNo = studentNo;
	}
}//class
