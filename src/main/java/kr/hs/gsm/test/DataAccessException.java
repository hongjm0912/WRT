package kr.hs.gsm.test;

import java.sql.SQLException;

//DB 접속·조회 실패. "데이터가 없음" 과 "DB 오류" 를 구분하기 위해 DAO 가 던진다.
//화면은 error.jsp 가, API 는 ApiServlet 이 받아서 안내 문구로 바꾼다.
public class DataAccessException extends RuntimeException {
	private static final long serialVersionUID = 1L;

	public DataAccessException(String where, Throwable cause) {
		super("DB 처리 실패: " + where, cause);
	}

	//UNIQUE 제약 위반(ORA-00001)인지 - 중복 등록은 오류가 아니라 안내 대상
	public static boolean isDuplicate(Throwable e) {
		return e instanceof SQLException && ((SQLException) e).getErrorCode() == 1;
	}

	//원인을 따라가며 DB 오류가 있는지 확인 (JSP 는 예외를 한 번 감싸서 던진다)
	public static boolean causedBy(Throwable e) {
		for(int depth = 0; e != null && depth < 10; depth++, e = e.getCause()) {
			if(e instanceof DataAccessException) return true;
		}
		return false;
	}

}//class
