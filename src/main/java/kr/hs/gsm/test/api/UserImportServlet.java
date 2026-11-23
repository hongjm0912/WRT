package kr.hs.gsm.test.api;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
import kr.hs.gsm.test.UserCsvParser;
import kr.hs.gsm.test.UserDAO;

/**
 * POST /api/v1/users/import - 명단 업로드 (교사)
 *   multipart/form-data, 필드명 file, UTF-8 CSV (엑셀에서 "CSV UTF-8" 로 저장)
 *   첫 줄 헤더: email,name,role,grade,class,number   (role: STUDENT / TEACHER, 교사는 학년·반·번호 비움)
 *   한 줄이라도 형식이 틀리거나 이메일이 중복되면 전체를 등록하지 않는다.
 */
@WebServlet("/api/v1/users/import")
@MultipartConfig(maxFileSize = 5 * 1024 * 1024, maxRequestSize = 6 * 1024 * 1024)
public class UserImportServlet extends ApiServlet {
	private static final long serialVersionUID = 1L;

	@Override
	protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
		requireTeacher(req);
		String contentType = req.getContentType();
		if(contentType == null || !contentType.toLowerCase(Locale.ROOT).startsWith("multipart/form-data")) {
			throw ApiException.badRequest("MULTIPART_REQUIRED", "multipart/form-data 로 업로드하세요.");
		}
		Part part;
		try {
			part = req.getPart("file");
		} catch (IllegalStateException e) {
			throw new ApiException(413, "FILE_TOO_LARGE", "파일은 5MB 이하만 올릴 수 있습니다.");
		}
		if(part == null || part.getSize() == 0) throw ApiException.badRequest("FILE_REQUIRED", "file 필드에 CSV 파일을 넣어 주세요.");

		UserCsvParser csv = UserCsvParser.parse(part.getInputStream());
		if(!csv.getErrors().isEmpty()) {
			Map<String, Object> body = new LinkedHashMap<String, Object>();
			body.put("code", "INVALID_ROWS");
			body.put("message", "형식이 틀린 행이 있어 등록하지 않았습니다.");
			body.put("errors", csv.getErrors());
			json(resp, 400, body);
			return;
		}
		if(csv.getFileError() != null) {
			String code = csv.getFileError().startsWith("첫 줄") ? "INVALID_HEADER" : "EMPTY_FILE";
			throw ApiException.badRequest(code, csv.getFileError());
		}

		int imported = new UserDAO().importUsers(csv.getUsers());
		if(imported == 0) throw ApiException.conflict("IMPORT_FAILED", "이미 등록된 이메일이 있어 등록하지 않았습니다.");
		json(resp, 201, result("imported", imported));
	}//doPost()

}//class
