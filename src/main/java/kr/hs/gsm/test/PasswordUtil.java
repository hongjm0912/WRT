package kr.hs.gsm.test;

import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;

import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

//비밀번호 암호화와 확인 (PBKDF2, 소금값 포함, JDK 기본 기능만 사용) - 담당: 류수연
//저장 형식: pbkdf2$반복횟수$소금값$해시 (모두 Base64)
public class PasswordUtil {

	private static final int ITERATIONS = 65536;
	private static final int KEY_BITS = 256;
	private static final SecureRandom RANDOM = new SecureRandom();
	//헷갈리는 글자(0, O, 1, l, I)를 뺀 임시 비밀번호용 글자
	private static final String ALPHABET = "abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789";

	private PasswordUtil() {}

	//암호화된 문자열 만들기
	public static String hash(String plain) {
		byte[] salt = new byte[16];
		RANDOM.nextBytes(salt);
		byte[] key = derive(plain, salt, ITERATIONS);
		Base64.Encoder enc = Base64.getEncoder();
		return "pbkdf2$" + ITERATIONS + "$" + enc.encodeToString(salt) + "$" + enc.encodeToString(key);
	}//hash()

	//입력한 비밀번호가 저장된 값과 맞는지 확인
	public static boolean verify(String plain, String stored) {
		if(plain == null || stored == null) return false;
		String[] p = stored.split("\\$");
		if(p.length != 4 || !p[0].equals("pbkdf2")) return false;
		try {
			int iterations = Integer.parseInt(p[1]);
			byte[] salt = Base64.getDecoder().decode(p[2]);
			byte[] expected = Base64.getDecoder().decode(p[3]);
			byte[] actual = derive(plain, salt, iterations);
			return MessageDigest.isEqual(expected, actual);	//시간차 공격을 막는 비교
		} catch (Exception e) {
			return false;
		}
	}//verify()

	//임시 비밀번호 (영문 대소문자 + 숫자 8자, 숫자와 영문이 모두 들어감)
	public static String randomPassword() {
		while(true) {
			StringBuilder sb = new StringBuilder();
			for(int i = 0; i < 8; i++) sb.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
			String pw = sb.toString();
			if(isStrong(pw)) return pw;
		}
	}//randomPassword()

	//새 비밀번호 규칙: 8자 이상, 영문과 숫자를 모두 포함
	public static boolean isStrong(String pw) {
		return pw != null && pw.length() >= 8 && pw.length() <= 64
				&& pw.matches(".*[A-Za-z].*") && pw.matches(".*\\d.*");
	}//isStrong()

	private static byte[] derive(String plain, byte[] salt, int iterations) {
		try {
			PBEKeySpec spec = new PBEKeySpec(plain.toCharArray(), salt, iterations, KEY_BITS);
			return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
		} catch (GeneralSecurityException e) {
			throw new IllegalStateException("비밀번호 암호화에 실패했습니다.", e);
		}
	}//derive()

}//class
