package kr.hs.gsm.test;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

//users 테이블 + 학생 요약 집계
public class UserDAO extends ProjectDAO {

	private static final String SELECT_USER =
		  "select id, email, name, role, grade, class_no, student_no, "
		+ "to_char(created_at, 'YYYY-MM-DD HH24:MI:SS') as created_at "
		+ "from users u ";

	//승인 봉사 누적 (분)
	private static final String SELECT_SUMMARY =
		  "select u.id, u.name, u.grade, u.class_no, u.student_no, "
		+ "nvl((select sum(v.minutes) from volunteers v "
		+ "     where v.student_id = u.id and v.status = 'APPROVED'), 0) as volunteer_minutes "
		+ "from users u ";

	//학생 검색 조건 (alias u 기준)
	static String studentWhere(Integer grade, Integer classNo, String q, List<Object> params) {
		StringBuilder where = new StringBuilder("where u.role = 'STUDENT' ");
		if(grade != null) {
			where.append("and u.grade = ? ");
			params.add(grade);
		}
		if(classNo != null) {
			where.append("and u.class_no = ? ");
			params.add(classNo);
		}
		if(q != null && !q.isBlank()) {
			where.append("and (u.name like ? or u.email like ?) ");
			params.add("%" + q.trim() + "%");
			params.add("%" + q.trim() + "%");
		}
		return where.toString();
	}//studentWhere()

	private UserDTO toUser(ResultSet rs) throws SQLException {
		UserDTO dto = new UserDTO();
		dto.setId(rs.getLong("id"));
		dto.setEmail(rs.getString("email"));
		dto.setName(rs.getString("name"));
		dto.setRole(rs.getString("role"));
		dto.setGrade(getIntOrNull(rs, "grade"));
		dto.setClassNo(getIntOrNull(rs, "class_no"));
		dto.setStudentNo(getIntOrNull(rs, "student_no"));
		dto.setCreatedAt(rs.getString("created_at"));
		return dto;
	}//toUser()

	private StudentSummaryDTO toSummary(ResultSet rs) throws SQLException {
		StudentSummaryDTO dto = new StudentSummaryDTO();
		dto.setStudentId(rs.getLong("id"));
		dto.setName(rs.getString("name"));
		dto.setVolunteerMinutes(rs.getInt("volunteer_minutes"));
		dto.setGrade(getIntOrNull(rs, "grade"));
		dto.setClassNo(getIntOrNull(rs, "class_no"));
		dto.setStudentNo(getIntOrNull(rs, "student_no"));
		return dto;
	}//toSummary()

	//사용자 1명 조회 (GET /me)
	public UserDTO getUser(long id) {
		UserDTO dto = null;
		try {
			conn = getConn();
			ps = conn.prepareStatement(SELECT_USER + "where u.id = ?");
			ps.setLong(1, id);
			rs = ps.executeQuery();
			if(rs.next()) dto = toUser(rs);
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getUser() Exception!!!");
			throw new DataAccessException("getUser", e);
		} finally {
			dbClose();
		}
		return dto;
	}//getUser()

	//이메일로 조회 (POST /auth/google - 구글 계정 이메일로 사용자 확인)
	public UserDTO getUserByEmail(String email) {
		UserDTO dto = null;
		try {
			conn = getConn();
			ps = conn.prepareStatement(SELECT_USER + "where u.email = ?");
			ps.setString(1, email);
			rs = ps.executeQuery();
			if(rs.next()) dto = toUser(rs);
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getUserByEmail() Exception!!!");
			throw new DataAccessException("getUserByEmail", e);
		} finally {
			dbClose();
		}
		return dto;
	}//getUserByEmail()

	//학생 목록 (GET /students?grade&class&q)
	public ArrayList<UserDTO> getStudentList(Integer grade, Integer classNo, String q) {
		ArrayList<UserDTO> list = new ArrayList<UserDTO>();
		List<Object> params = new ArrayList<Object>();
		String sql = SELECT_USER + studentWhere(grade, classNo, q, params)
				   + "order by u.grade, u.class_no, u.student_no";
		try {
			conn = getConn();
			ps = conn.prepareStatement(sql);
			bind(ps, params);
			rs = ps.executeQuery();
			while(rs.next()) list.add(toUser(rs));
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getStudentList() Exception!!!");
			throw new DataAccessException("getStudentList", e);
		} finally {
			dbClose();
		}
		return list;
	}//getStudentList()

	//DataGSM 로그인 때 학생의 학년·반·번호 갱신
	public boolean updateStudentProfile(long id, UserDTO profile) {
		boolean ok = false;
		try {
			conn = getConn();
			ps = conn.prepareStatement("update users set grade = ?, class_no = ?, student_no = ? where id = ? and role = 'STUDENT'");
			ps.setInt(1, profile.getGrade());
			ps.setInt(2, profile.getClassNo());
			ps.setInt(3, profile.getStudentNo());
			ps.setLong(4, id);
			ok = ps.executeUpdate() == 1;
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("updateStudentProfile() Exception!!!");
		} finally {
			dbClose();
		}
		return ok;
	}//updateStudentProfile()

	//명단 업로드 (POST /users/import) - 일괄 등록, 성공 건수 반환 (하나라도 실패하면 전체 취소)
	public int importUsers(List<UserDTO> users) {
		int count = 0;
		String sql = "insert into users (id, email, name, role, grade, class_no, student_no) "
				   + "values (seq_users.nextval, ?, ?, ?, ?, ?, ?)";
		try {
			conn = getConn();
			conn.setAutoCommit(false);
			ps = conn.prepareStatement(sql);
			for(UserDTO u : users) {
				List<Object> params = new ArrayList<Object>();
				params.add(u.getEmail());
				params.add(u.getName());
				params.add(u.getRole());
				params.add(u.getGrade());
				params.add(u.getClassNo());
				params.add(u.getStudentNo());
				bind(ps, params);
				ps.addBatch();
			}
			ps.executeBatch();
			conn.commit();
			count = users.size();
		} catch (Exception e) {
			rollback();
			e.printStackTrace();
			System.out.println("importUsers() Exception!!!");
			if(!DataAccessException.isDuplicate(e)) throw new DataAccessException("importUsers", e);
		} finally {
			dbClose();
		}
		return count;
	}//importUsers()

	//학생 요약 (GET /students/{id}/summary, GET /me 합계)
	public StudentSummaryDTO getStudentSummary(long studentId) {
		StudentSummaryDTO dto = null;
		try {
			conn = getConn();
			ps = conn.prepareStatement(SELECT_SUMMARY + "where u.id = ?");
			ps.setLong(1, studentId);
			rs = ps.executeQuery();
			if(rs.next()) dto = toSummary(rs);
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getStudentSummary() Exception!!!");
			throw new DataAccessException("getStudentSummary", e);
		} finally {
			dbClose();
		}
		return dto;
	}//getStudentSummary()

	//학년·반 학생별 요약 목록 (GET /stats)
	public ArrayList<StudentSummaryDTO> getSummaryList(Integer grade, Integer classNo) {
		ArrayList<StudentSummaryDTO> list = new ArrayList<StudentSummaryDTO>();
		List<Object> params = new ArrayList<Object>();
		String sql = SELECT_SUMMARY + studentWhere(grade, classNo, null, params)
				   + "order by u.grade, u.class_no, u.student_no";
		try {
			conn = getConn();
			ps = conn.prepareStatement(sql);
			bind(ps, params);
			rs = ps.executeQuery();
			while(rs.next()) list.add(toSummary(rs));
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getSummaryList() Exception!!!");
			throw new DataAccessException("getSummaryList", e);
		} finally {
			dbClose();
		}
		return list;
	}//getSummaryList()

	//반·학년 현황 (teacher/classStatus.jsp, /export/classStatus.xlsx)
	//  봉사: 승인 건 + 봉사일이 해당 학기 안 (3~8월 1학기, 9월~다음 해 2월 2학기)
	//  sort: number(학년·반·번호, 기본) / volunteer(봉사 많은 순) / volunteerAsc(봉사 적은 순)
	public ArrayList<StudentSummaryDTO> getClassStatus(Integer grade, Integer classNo, String semester, String sort) {
		ArrayList<StudentSummaryDTO> list = new ArrayList<StudentSummaryDTO>();
		if(semester == null || !semester.matches("\\d{4}-[12]")) return list;
		int year = Integer.parseInt(semester.substring(0, 4));
		boolean first = semester.endsWith("-1");
		String from = first ? year + "-03-01" : year + "-09-01";
		String to = first ? year + "-09-01" : (year + 1) + "-03-01";	//미포함 (다음 날짜 전까지)

		String order;
		if("volunteer".equals(sort)) order = "volunteer_minutes desc, ";
		else if("volunteerAsc".equals(sort)) order = "volunteer_minutes asc, ";
		else order = "";

		List<Object> params = new ArrayList<Object>();
		params.add(from);
		params.add(to);
		String sql = "select u.id, u.name, u.grade, u.class_no, u.student_no, "
				   + "nvl((select sum(v.minutes) from volunteers v "
				   + "     where v.student_id = u.id and v.status = 'APPROVED' "
				   + "     and v.vol_date >= to_date(?, 'YYYY-MM-DD') and v.vol_date < to_date(?, 'YYYY-MM-DD')), 0) as volunteer_minutes "
				   + "from users u "
				   + studentWhere(grade, classNo, null, params)
				   + "order by " + order + "u.grade, u.class_no, u.student_no";
		try {
			conn = getConn();
			ps = conn.prepareStatement(sql);
			bind(ps, params);
			rs = ps.executeQuery();
			while(rs.next()) list.add(toSummary(rs));
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("getClassStatus() Exception!!!");
			throw new DataAccessException("getClassStatus", e);
		} finally {
			dbClose();
		}
		return list;
	}//getClassStatus()

}//class
