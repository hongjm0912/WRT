package kr.hs.gsm.test;

import java.io.Serializable;

//users 테이블 (로그인 세션에 저장되므로 Serializable)
public class UserDTO implements Serializable {
	private static final long serialVersionUID = 1L;

	private long id;
	private String email;
	private String name;
	private String role;		//STUDENT / TEACHER
	private Integer grade;		//학년 (교사는 null)
	private Integer classNo;	//반
	private Integer studentNo;	//번호
	private String createdAt;
	private boolean mustChange;	//임시 비밀번호라 첫 로그인 때 바꿔야 함 (비밀번호 로그인에서만 true)

	private boolean hasPassword;	//이메일·비밀번호로 로그인한 세션 (비밀번호 변경 메뉴를 보여 줄지 판단)

	public boolean isHasPassword() {
		return hasPassword;
	}
	public void setHasPassword(boolean hasPassword) {
		this.hasPassword = hasPassword;
	}
	public boolean isMustChange() {
		return mustChange;
	}
	public void setMustChange(boolean mustChange) {
		this.mustChange = mustChange;
	}
	public long getId() {
		return id;
	}
	public void setId(long id) {
		this.id = id;
	}
	public String getEmail() {
		return email;
	}
	public void setEmail(String email) {
		this.email = email;
	}
	public String getName() {
		return name;
	}
	public void setName(String name) {
		this.name = name;
	}
	public String getRole() {
		return role;
	}
	public void setRole(String role) {
		this.role = role;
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
	public String getCreatedAt() {
		return createdAt;
	}
	public void setCreatedAt(String createdAt) {
		this.createdAt = createdAt;
	}
}//class
