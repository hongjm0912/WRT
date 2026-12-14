package kr.hs.gsm.test.web;

import java.io.IOException;
import java.io.InputStream;

//증빙 파일의 "내용"이 확장자와 맞는지 확인 (이름만 바꾼 파일 차단) - 화면과 API 가 같이 사용
public class FileCheck {

	private FileCheck() {}

	//파일 앞부분(시그니처)이 확장자와 맞으면 true. ext 는 소문자 (pdf, jpg, jpeg, png)
	public static boolean matches(InputStream in, String ext) throws IOException {
		byte[] head = in.readNBytes(8);
		if("pdf".equals(ext)) return startsWith(head, '%', 'P', 'D', 'F');
		if("png".equals(ext)) return startsWith(head, 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A);
		if("jpg".equals(ext) || "jpeg".equals(ext)) return startsWith(head, 0xFF, 0xD8, 0xFF);
		return false;
	}//matches()

	private static boolean startsWith(byte[] head, int... signature) {
		if(head.length < signature.length) return false;
		for(int i = 0; i < signature.length; i++) {
			if((head[i] & 0xFF) != signature[i]) return false;
		}
		return true;
	}//startsWith()

}//class
