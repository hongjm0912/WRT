package kr.hs.gsm.test;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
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

	public static UserCsvParser parse(InputStream in) throws IOException {
		UserCsvParser p = new UserCsvParser();
		try (BufferedReader reader = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8))) {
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

	private static UserDTO parseRow(String[] cols, Set<String> emails) {
		String email = cols[0].trim().toLowerCase(Locale.ROOT);
		String name = cols[1].trim();
		String role = cols[2].trim().toUpperCase(Locale.ROOT);

		if(!email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+")) throw new IllegalArgumentException("이메일 형식이 올바르지 않습니다.");
		if(!emails.add(email)) throw new IllegalArgumentException("파일 안에 같은 이메일이 또 있습니다.");
		if(name.isEmpty()) throw new IllegalArgumentException("이름이 비어 있습니다.");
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
