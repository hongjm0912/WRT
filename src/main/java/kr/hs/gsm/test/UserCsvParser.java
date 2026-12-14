package kr.hs.gsm.test;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.StringReader;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/**
 * 명단 CSV 읽기 - 명단 설정 화면(/user/import)과 API(/api/v1/users/import)가 같이 사용 (담당: 김지유)
 *   UTF-8 CSV (엑셀에서 "CSV UTF-8" 로 저장)
 *   첫 줄 헤더: email,name,role,grade,class,number   (role: STUDENT / TEACHER, 교사는 학년·반·번호 비움)
 *   형식이 틀린 행은 errors 에 "N행: 사유" 로 모은다. 하나라도 있으면 등록하지 않는다.
 */
public class UserCsvParser {

	public static final String[] HEADER = {"email", "name", "role", "grade", "class", "number"};
	public static final String HEADER_LINE = String.join(",", HEADER);

	private final List<UserDTO> users = new ArrayList<UserDTO>();
	private final List<String> errors = new ArrayList<String>();
	private String fileError;	//파일 전체 문제 (빈 파일, 헤더 틀림)

	public static final int MAX_ROWS = 500;	//한 번에 등록할 수 있는 최대 인원 (비밀번호 암호화 시간 때문)

	public static UserCsvParser parse(InputStream in) throws IOException {
		UserCsvParser p = new UserCsvParser();
		//UTF-8 이 아니면(엑셀 기본 저장 형식) 이름이 깨진 채 등록되므로 거절한다
		String text;
		try {
			text = StandardCharsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(in.readAllBytes())).toString();
		} catch (CharacterCodingException e) {
			p.fileError = "글자가 깨지는 파일입니다. 엑셀에서 \"CSV UTF-8(쉼표로 분리)\" 형식으로 저장해 주세요.";
			return p;
		}
		try (BufferedReader reader = new BufferedReader(new StringReader(text))) {
			String header = reader.readLine();
			if(header == null) {
				p.fileError = "빈 파일입니다.";
				return p;
			}
			header = header.replace("﻿", "").trim().toLowerCase(Locale.ROOT);	//엑셀 BOM 제거
			if(!header.replace(" ", "").equals(HEADER_LINE)) {
				p.fileError = "첫 줄은 " + HEADER_LINE + " 이어야 합니다.";
				return p;
			}

			Set<String> emails = new HashSet<String>();
			String line;
			int lineNo = 1;
			while((line = reader.readLine()) != null) {
				lineNo++;
				if(line.isBlank()) continue;
				if(p.users.size() + p.errors.size() >= MAX_ROWS) {
					p.fileError = "한 번에 " + MAX_ROWS + "명까지만 등록할 수 있습니다. 파일을 나눠 올려 주세요.";
					return p;
				}
				String[] cols = line.split(",", -1);
				if(cols.length != HEADER.length) {
					p.errors.add(lineNo + "행: 칸 수가 " + HEADER.length + "개가 아닙니다.");
					continue;
				}
				try {
					p.users.add(parseRow(cols, emails));
				} catch (IllegalArgumentException e) {
					p.errors.add(lineNo + "행: " + e.getMessage());
				}
			}
		}
		if(p.errors.isEmpty() && p.users.isEmpty()) p.fileError = "등록할 사용자가 없습니다.";
		return p;
	}//parse()

	//명단 설정 화면에서 학생 한 명을 추가·수정할 때 - CSV 한 줄과 같은 규칙으로 검사 (틀리면 IllegalArgumentException)
	public static UserDTO parseStudent(String email, String name, String grade, String classNo, String studentNo) {
		String[] cols = {nz(email), nz(name), "STUDENT", nz(grade), nz(classNo), nz(studentNo)};
		return parseRow(cols, new HashSet<String>());
	}

	private static String nz(String s) {
		return s == null ? "" : s;
	}

	private static UserDTO parseRow(String[] cols, Set<String> emails) {
		String email = cols[0].trim().toLowerCase(Locale.ROOT);
		String name = cols[1].trim();
		String role = cols[2].trim().toUpperCase(Locale.ROOT);

		if(!email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+")) throw new IllegalArgumentException("이메일 형식이 올바르지 않습니다.");
		if(!emails.add(email)) throw new IllegalArgumentException("파일 안에 같은 이메일이 또 있습니다.");
		if(name.isEmpty()) throw new IllegalArgumentException("이름이 비어 있습니다.");
		//DB 칸 크기(바이트)를 넘으면 전체 등록이 실패하므로 행 번호와 함께 미리 알려 준다
		if(email.getBytes(StandardCharsets.UTF_8).length > 100) throw new IllegalArgumentException("이메일이 너무 깁니다.");
		if(name.getBytes(StandardCharsets.UTF_8).length > 50) throw new IllegalArgumentException("이름이 너무 깁니다. (한글 16자 이내)");
		if(!role.equals("STUDENT") && !role.equals("TEACHER")) throw new IllegalArgumentException("role 은 STUDENT 또는 TEACHER 입니다.");

		UserDTO u = new UserDTO();
		u.setEmail(email);
		u.setName(name);
		u.setRole(role);
		if(role.equals("STUDENT")) {
			u.setGrade(number(cols[3], "grade", 1, 3));
			u.setClassNo(number(cols[4], "class", 1, 99));
			u.setStudentNo(number(cols[5], "number", 1, 99));
		}
		return u;
	}

	private static Integer number(String value, String name, int min, int max) {
		int n;
		try {
			n = Integer.parseInt(value.trim());
		} catch (NumberFormatException e) {
			throw new IllegalArgumentException("학생은 " + name + " 를 숫자로 입력해야 합니다.");
		}
		if(n < min || n > max) throw new IllegalArgumentException(name + " 는 " + min + "~" + max + " 사이여야 합니다.");
		return n;
	}

	public List<UserDTO> getUsers() {
		return users;
	}
	public List<String> getErrors() {
		return errors;
	}
	public String getFileError() {
		return fileError;
	}
	//등록해도 되는지 (파일 문제도, 틀린 행도 없음)
	public boolean isOk() {
		return fileError == null && errors.isEmpty();
	}

}//class
