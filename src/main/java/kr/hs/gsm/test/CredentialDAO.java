package kr.hs.gsm.test;

import java.util.List;
import java.util.Map;

//아이디(이메일)·비밀번호 로그인 - users.password_hash / must_change 컬럼 사용 - 담당: 류수연
//컬럼이 아직 없는 DB(이미 운영 중인 서버)는 처음 한 번 자동으로 추가한다.
public class CredentialDAO extends ProjectDAO {

	private static volatile boolean schemaReady = false;

	//컬럼이 없으면 추가 (운영 서버의 db.sql 을 다시 실행하지 않고도 반영되도록)
	private static synchronized void ensureSchema() {
		if(schemaReady) return;
		CredentialDAO dao = new CredentialDAO();
		try {
			dao.conn = dao.getConn();
			dao.ps = dao.conn.prepareStatement("select count(*) from user_tab_columns where table_name = 'USERS' and column_name = 'PASSWORD_HASH'");
			dao.rs = dao.ps.executeQuery();
			dao.rs.next();
			boolean exists = dao.rs.getInt(1) > 0;
			dao.rs.close();
			dao.ps.close();
			if(!exists) {
				dao.ps = dao.conn.prepareStatement("alter table users add (password_hash varchar2(200), must_change char(1) default 'N')");
				dao.ps.execute();
				System.out.println("users 테이블에 password_hash, must_change 컬럼을 추가했습니다.");
			}
			schemaReady = true;
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("ensureSchema() Exception!!!");
		} finally {
			dao.dbClose();
		}
	}//ensureSchema()

	//이메일·비밀번호 확인 - 맞으면 사용자(mustChange 포함), 틀리거나 비밀번호가 없으면 null
	public UserDTO authenticate(String email, String password) {
		ensureSchema();
		if(email == null || password == null || email.isBlank() || password.isEmpty()) return null;
		String realEmail = null, hash = null, must = null;
		try {
			conn = getConn();
			ps = conn.prepareStatement("select email, password_hash, must_change from users where lower(email) = lower(?)");
			ps.setString(1, email.trim());
			rs = ps.executeQuery();
			if(rs.next()) {
				realEmail = rs.getString(1);
				hash = rs.getString(2);
				must = rs.getString(3);
			}
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("authenticate() Exception!!!");
			throw new DataAccessException("authenticate", e);
		} finally {
			dbClose();
		}
		//계정이 없어도 같은 시간이 걸리도록 항상 검증 (계정 존재 여부를 시간으로 알아내지 못하게)
		boolean ok = PasswordUtil.verify(password, hash != null ? hash : DUMMY_HASH);
		if(realEmail == null || hash == null || !ok) return null;
		UserDTO user = new UserDAO().getUserByEmail(realEmail);
		if(user != null) {
			user.setMustChange("Y".equals(must));
			user.setHasPassword(true);
		}
		return user;
	}//authenticate()

	private static final String DUMMY_HASH = PasswordUtil.hash("dummy-password-for-timing");

	//비밀번호 저장 (mustChange=true 면 다음 로그인 때 바꾸게 함)
	public boolean setPassword(long userId, String plain, boolean mustChange) {
		ensureSchema();
		boolean ok = false;
		try {
			conn = getConn();
			ps = conn.prepareStatement("update users set password_hash = ?, must_change = ? where id = ?");
			ps.setString(1, PasswordUtil.hash(plain));
			ps.setString(2, mustChange ? "Y" : "N");
			ps.setLong(3, userId);
			ok = ps.executeUpdate() == 1;
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("setPassword() Exception!!!");
		} finally {
			dbClose();
		}
		return ok;
	}//setPassword()

	//학생 비밀번호 재설정 - 새 임시 비밀번호를 돌려줌 (학생 계정만, 실패하면 null)
	public String resetPassword(long userId) {
		ensureSchema();
		String temp = PasswordUtil.randomPassword();
		String hash = PasswordUtil.hash(temp);
		int updated = 0;
		try {
			conn = getConn();
			ps = conn.prepareStatement("update users set password_hash = ?, must_change = 'Y' where id = ? and role = 'STUDENT'");
			ps.setString(1, hash);
			ps.setLong(2, userId);
			updated = ps.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
			System.out.println("resetPassword() Exception!!!");
		} finally {
			dbClose();
		}
		return updated == 1 ? temp : null;
	}//resetPassword()

	//명단 일괄 등록 + 사람마다 임시 비밀번호 발급 (하나라도 실패하면 전체 취소)
	//credentials 에 email → 임시 비밀번호(암호화 전)를 담아 돌려준다. 성공 건수 반환.
	public int importWithPasswords(List<UserDTO> users, Map<String, String> credentials) {
		ensureSchema();
		int count = 0;
		String sql = "insert into users (id, email, name, role, grade, class_no, student_no, password_hash, must_change) "
				   + "values (seq_users.nextval, ?, ?, ?, ?, ?, ?, ?, 'Y')";
		try {
			conn = getConn();
			conn.setAutoCommit(false);
			ps = conn.prepareStatement(sql);
			for(UserDTO u : users) {
				String temp = PasswordUtil.randomPassword();
				credentials.put(u.getEmail(), temp);
				java.util.List<Object> params = new java.util.ArrayList<Object>();
				params.add(u.getEmail());
				params.add(u.getName());
				params.add(u.getRole());
				params.add(u.getGrade());
				params.add(u.getClassNo());
				params.add(u.getStudentNo());
				params.add(PasswordUtil.hash(temp));
				bind(ps, params);
				ps.addBatch();
			}
			ps.executeBatch();
			conn.commit();
			count = users.size();
		} catch (Exception e) {
			try { if(conn != null) conn.rollback(); } catch (Exception ignore) {}
			credentials.clear();
			e.printStackTrace();
			System.out.println("importWithPasswords() Exception!!!");
			if(!DataAccessException.isDuplicate(e)) throw new DataAccessException("importWithPasswords", e);
		} finally {
			dbClose();
		}
		return count;
	}//importWithPasswords()

}//class
