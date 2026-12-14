<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.Collection" %>
<%@ page import="java.util.HashSet" %>
<%@ page import="java.util.Locale" %>
<%@ page import="java.util.Set" %>
<%@ page import="java.io.InputStream" %>
<%@ page import="java.nio.charset.StandardCharsets" %>
<%@ page import="java.nio.file.Files" %>
<%@ page import="java.nio.file.Path" %>
<%@ page import="java.nio.file.Paths" %>
<%@ page import="java.nio.file.StandardCopyOption" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="kr.hs.gsm.test.web.DateInput" %>
<%@ page import="jakarta.servlet.http.Part" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDAO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerFileDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.api.VolunteerServlet" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%!
	//화면 1 봉사 등록·상세·수정·삭제 (V-01) - 담당: 김민아
	//※ 파일 업로드(multipart)를 받기 위해 web.xml 에 이 JSP 를 <multipart-config> 와 함께 등록해 두었다.
	static final int MAX_FILES = 3;				//증빙 최대 개수
	static final int MAX_DAY_MINUTES = 480;		//같은 날 합계 경고 기준 8시간 (규칙 4)
	static final Set<String> ALLOWED_EXT = Set.of("pdf", "jpg", "jpeg", "png");

	//HTML 출력용 escape
	static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}

	static boolean has(String value) {
		return value != null && !value.isBlank();
	}

	static long toLong(String value) {
		try { return Long.parseLong(value.trim()); } catch (Exception e) { return 0; }
	}

	//Oracle VARCHAR2 는 바이트 길이 (한글 1글자 = 3바이트)
	static int bytes(String value) {
		return value == null ? 0 : value.getBytes(StandardCharsets.UTF_8).length;
	}

	//상태 코드 치환
	static String statusName(String status) {
		if("DRAFT".equals(status)) return "임시저장";
		if("SUBMITTED".equals(status)) return "제출됨";
		if("APPROVED".equals(status)) return "승인";
		if("REJECTED".equals(status)) return "반려";
		return status;
	}

	static String ext(String fileName) {
		int dot = fileName.lastIndexOf('.');
		return dot < 0 ? "" : fileName.substring(dot + 1).toLowerCase(Locale.ROOT);
	}

	//DB 에 저장된 경로 → 업로드 폴더 안 실제 파일 (web.VolunteerFileServlet 과 같은 규칙)
	static Path diskPath(Path baseDir, String filePath) {
		String relative = filePath.replace('\\', '/');
		if(relative.startsWith("/upload/")) relative = relative.substring("/upload/".length());
		while(relative.startsWith("/")) relative = relative.substring(1);
		Path target = baseDir.resolve(relative).normalize();
		return target.startsWith(baseDir) ? target : null;
	}

	static void deleteDisk(Path baseDir, VolunteerFileDTO f) {
		try {
			Path target = diskPath(baseDir, f.getFilePath());
			if(target != null) Files.deleteIfExists(target);
		} catch (Exception e) {
			e.printStackTrace();
		}
	}
%>
<%
	// ① 로그인·역할 확인 (학생만)
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser == null || !ApiServlet.ROLE_STUDENT.equals(loginUser.getRole())) {
		response.sendRedirect(request.getContextPath() + "/login.jsp");
		return;
	}
	request.setCharacterEncoding("UTF-8");
	String ctx = request.getContextPath();
	VolunteerDAO dao = new VolunteerDAO();
	Path baseDir = VolunteerServlet.uploadDir(application);
	String msg = "";

	// ② 첨부 파일 받기 (multipart 요청일 때만). 10MB 초과면 IllegalStateException
	boolean isPost = "POST".equals(request.getMethod());
	Collection<Part> parts = new ArrayList<Part>();
	if(isPost && request.getContentType() != null && request.getContentType().startsWith("multipart/")) {
		try {
			parts = request.getParts();
		} catch (IllegalStateException e) {
			msg = "증빙 파일은 1개당 10MB 이하만 첨부할 수 있습니다.";
		}
	}
	String action = msg.isEmpty() ? request.getParameter("action") : null;

	// ③ 수정·상세: 본인 기록인지 확인
	long id = toLong(request.getParameter("id"));
	VolunteerDTO vol = null;
	ArrayList<VolunteerFileDTO> files = new ArrayList<VolunteerFileDTO>();
	if(id > 0) {
		vol = dao.getVolunteer(id);
		if(vol == null || vol.getStudentId() != loginUser.getId()) {
			response.sendRedirect(ctx + "/student/myVolunteers.jsp");
			return;
		}
		files = dao.getFileList(id);
	}
	boolean isDraft = vol == null || "DRAFT".equals(vol.getStatus());

	//화면에 채울 값 (기본: 기존 기록 / 새 등록이면 빈 값)
	VolunteerDTO view = vol != null ? vol : new VolunteerDTO();

	// ④ 반려 건 다시 작성: 내용을 복사해서 새 등록 화면으로 (규칙 1)
	long copy = toLong(request.getParameter("copy"));
	if(vol == null && copy > 0) {
		VolunteerDTO src = dao.getVolunteer(copy);
		if(src != null && src.getStudentId() == loginUser.getId() && "REJECTED".equals(src.getStatus())) {
			view.setOrg(src.getOrg());
			view.setVolDate(src.getVolDate());
			view.setMinutes(src.getMinutes());
			view.setContent(src.getContent());
		}
	}

	// ⑤ 삭제 (임시저장 건만: DELETE ... WHERE status = 'DRAFT', 증빙은 ON DELETE CASCADE)
	if(isPost && "delete".equals(action)) {
		if(vol == null || !isDraft) {
			msg = "임시저장 상태인 기록만 삭제할 수 있습니다.";
		} else if(dao.deleteVolunteer(id, loginUser.getId()) == 1) {
			for(VolunteerFileDTO f : files) deleteDisk(baseDir, f);
			try { Files.deleteIfExists(baseDir.resolve("volunteers/" + id)); } catch (Exception e) { }	//빈 폴더 정리
			response.sendRedirect(ctx + "/student/myVolunteers.jsp?done=deleted");
			return;
		} else {
			msg = "삭제하지 못했습니다. 이미 제출된 기록인지 확인하세요.";
		}
	}

	// ⑥ 임시저장 / 제출
	if(isPost && ("save".equals(action) || "submit".equals(action))) {
		VolunteerDTO form = new VolunteerDTO();
		form.setId(id);
		form.setStudentId(loginUser.getId());
		form.setOrg(request.getParameter("org") == null ? "" : request.getParameter("org").trim());
		form.setVolDate(request.getParameter("volDate") == null ? "" : request.getParameter("volDate").trim());
		form.setMinutes((int) toLong(request.getParameter("minutes")));
		form.setContent(request.getParameter("content") == null ? "" : request.getParameter("content").trim());

		//삭제 체크한 기존 파일
		Set<Long> deleteIds = new HashSet<Long>();
		String[] del = request.getParameterValues("deleteFileIds");
		if(del != null) for(String d : del) deleteIds.add(toLong(d));
		int kept = 0;
		for(VolunteerFileDTO f : files) if(!deleteIds.contains(f.getId())) kept++;

		//새로 올린 파일
		ArrayList<Part> uploads = new ArrayList<Part>();
		for(Part p : parts) {
			if("files".equals(p.getName()) && p.getSize() > 0) uploads.add(p);
		}

		//입력값 검증
		LocalDate date = DateInput.parse(form.getVolDate());
		if(date != null) form.setVolDate(date.toString());	//저장·비교는 YYYY-MM-DD 로 통일
		String error = null;
		if(!isDraft) error = "제출된 기록은 수정할 수 없습니다.";
		else if(!has(form.getOrg())) error = "기관명을 입력하세요.";
		else if(bytes(form.getOrg()) > 100) error = "기관명이 너무 깁니다. (한글 33자 이내)";
		else if(!has(form.getVolDate())) error = "활동일을 입력하세요.";
		else if(date == null) error = "활동일을 2007 09 08 처럼 연 월 일 순서로, 실제 있는 날짜로 입력하세요.";
		else if(date.getYear() < 2000) error = "활동일의 연도를 확인하세요.";
		else if(date.isAfter(LocalDate.now())) error = "활동일은 오늘보다 뒤일 수 없습니다.";
		else if(form.getMinutes() <= 0 || form.getMinutes() % 30 != 0 || form.getMinutes() > MAX_DAY_MINUTES) error = "시간은 0.5시간 단위로 선택하세요.";
		else if(bytes(form.getContent()) > 1000) error = "활동 내용이 너무 깁니다. (한글 330자 이내)";
		else if(kept + uploads.size() > MAX_FILES) error = "증빙 파일은 최대 " + MAX_FILES + "개까지 첨부할 수 있습니다.";
		else if("submit".equals(action) && kept + uploads.size() == 0) error = "증빙 서류를 1개 이상 첨부해야 제출할 수 있습니다.";
		else {
			for(Part p : uploads) {
				String name = p.getSubmittedFileName() == null ? "" : Paths.get(p.getSubmittedFileName()).getFileName().toString();
				if(!ALLOWED_EXT.contains(ext(name))) { error = "증빙은 pdf, jpg, jpeg, png 파일만 올릴 수 있습니다."; break; }
				try (InputStream head = p.getInputStream()) {
					if(!kr.hs.gsm.test.web.FileCheck.matches(head, ext(name))) { error = name + " 파일의 내용이 확장자와 다릅니다. 원본 사진이나 PDF를 올려 주세요."; break; }
				}
			}
		}

		if(error != null) {
			msg = error + (uploads.isEmpty() ? "" : " (첨부 파일은 다시 선택해 주세요)");
			view = form;	//입력한 값 유지
		} else {
			//같은 날 합계 확인: 480분을 넘으면 바로 제출하지 않고 임시저장 후 경고 (확인 체크하면 제출)
			boolean submit = "submit".equals(action);
			int dayTotal = dao.getDayMinutes(loginUser.getId(), form.getVolDate(), id) + form.getMinutes();
			boolean overBlocked = submit && dayTotal > MAX_DAY_MINUTES && !"Y".equals(request.getParameter("confirmOver"));
			if(overBlocked) submit = false;

			//기존 파일 삭제는 DRAFT 일 때만 되므로 상태를 바꾸기 전에 처리
			for(VolunteerFileDTO f : files) {
				if(deleteIds.contains(f.getId()) && dao.deleteFile(f.getId(), id, loginUser.getId()) == 1) deleteDisk(baseDir, f);
			}

			//봉사 기록 저장 (새 등록 INSERT / 임시저장 건 UPDATE)
			long savedId = id;
			if(id == 0) {
				form.setStatus("DRAFT");
				savedId = dao.insertVolunteer(form);
			}
			if(savedId == 0) {
				msg = "저장하지 못했습니다. 잠시 후 다시 시도하세요.";
				view = form;
			} else {
				//증빙 파일 저장 → volunteer_files INSERT
				//경로: {업로드 폴더}/volunteers/{봉사번호}/{시각}_{파일명}
				int failed = 0;
				for(Part p : uploads) {
					String original = Paths.get(p.getSubmittedFileName()).getFileName().toString();
					String safeName = original.replaceAll("[\\\\/:*?\"<>|\\s]+", "_");
					String relative = "volunteers/" + savedId + "/" + System.currentTimeMillis() + "_" + safeName;
					Path target = baseDir.resolve(relative).normalize();
					if(!target.startsWith(baseDir)) { failed++; continue; }
					Files.createDirectories(target.getParent());
					try (InputStream in = p.getInputStream()) {
						Files.copy(in, target, StandardCopyOption.REPLACE_EXISTING);
					}
					VolunteerFileDTO f = new VolunteerFileDTO();
					f.setVolunteerId(savedId);
					f.setFileName(original);
					f.setFilePath(relative);
					if(dao.insertFile(f) == 0) {
						Files.deleteIfExists(target);
						failed++;
					}
				}

				//마지막에 상태 반영 (제출이면 SUBMITTED, 본인 DRAFT 건만 UPDATE)
				form.setId(savedId);
				form.setStatus(submit && failed == 0 ? "SUBMITTED" : "DRAFT");
				if(dao.updateVolunteer(form) == 0) {
					msg = "저장하지 못했습니다. 이미 제출된 기록인지 확인하세요.";
				} else if(failed > 0) {
					response.sendRedirect(ctx + "/student/volunteerForm.jsp?id=" + savedId + "&done=fileFail");
					return;
				} else if(overBlocked) {
					response.sendRedirect(ctx + "/student/volunteerForm.jsp?id=" + savedId + "&done=over&total=" + dayTotal);
					return;
				} else if(submit) {
					response.sendRedirect(ctx + "/student/myVolunteers.jsp?done=submitted");
					return;
				} else {
					response.sendRedirect(ctx + "/student/volunteerForm.jsp?id=" + savedId + "&done=saved");
					return;
				}
			}
		}
	}

	// ⑦ 처리 결과 메시지 (redirect 후)
	String done = request.getParameter("done");
	boolean overWarn = "over".equals(done);
	if(msg.isEmpty()) {
		if("saved".equals(done)) msg = "임시저장되었습니다.";
		if("fileFail".equals(done)) msg = "일부 증빙 파일을 저장하지 못해 임시저장 상태로 두었습니다. 파일을 다시 첨부해 주세요.";
		if(overWarn) msg = "같은 날 봉사 시간 합계가 " + ExportServlet.formatMinutes((int) toLong(request.getParameter("total")))
				+ "으로 8시간을 넘습니다. 임시저장해 두었으니 내용을 확인한 뒤 다시 제출하세요.";
	}
	int remain = MAX_FILES - files.size();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><%= vol == null ? "봉사 등록" : (isDraft ? "봉사 수정" : "봉사 상세") %> - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
<script>
	//뒤로 가기로 돌아오면 잠근 버튼을 다시 풀어 준다
	window.addEventListener("pageshow", function(e) {
		var form = document.getElementById("volForm");
		if(!e.persisted || !form) return;
		delete form.dataset.sending;
		form.querySelectorAll(".ui-form-footer button").forEach(function(b) { b.disabled = false; });
	});
	function doAction(action) {
		var form = document.getElementById("volForm");
		if(action != "delete" && !form.reportValidity()) return false;
		//첨부 파일 크기 확인 (10MB)
		var inputs = document.getElementsByName("files");
		for(var i = 0; i < inputs.length; i++) {
			var f = inputs[i].files[0];
			if(!inputs[i].disabled && f && f.size > 10 * 1024 * 1024) { alert(f.name + " : 10MB 를 넘는 파일은 첨부할 수 없습니다."); return false; }
		}
		//증빙 없이는 제출 불가 (남겨 둔 기존 파일 + 새로 고른 파일)
		if(action == "submit") {
			var count = document.querySelectorAll(".delFile:not(:checked)").length;
			for(var i = 0; i < inputs.length; i++) if(!inputs[i].disabled && inputs[i].files.length > 0) count++;
			if(count == 0) { alert("증빙 서류를 1개 이상 첨부해야 제출할 수 있습니다."); return false; }
		}
		if(action == "submit" && !confirm("제출하면 수정할 수 없습니다. 제출할까요?")) return false;
		if(action == "delete" && !confirm("임시저장한 기록을 삭제할까요? 첨부한 증빙도 함께 삭제됩니다.")) return false;
		//두 번 눌러 같은 기록이 두 번 저장되지 않게 버튼을 잠근다
		if(form.dataset.sending) return false;
		form.dataset.sending = "1";
		form.querySelectorAll(".ui-form-footer button").forEach(function(b) { b.disabled = true; });
		form.elements["action"].value = action;
		form.submit();
		return false;
	}
	//기존 파일 '삭제' 체크 수만큼 새 파일 칸을 열어 줌
	function refreshFiles() {
		var checked = document.querySelectorAll(".delFile:checked").length;
		var open = <%= remain %> + checked;
		var inputs = document.getElementsByName("files");
		for(var i = 0; i < inputs.length; i++) {
			inputs[i].disabled = i >= open;
			inputs[i].parentNode.style.display = i >= open ? "none" : "";
			if(i >= open) inputs[i].value = "";
		}
	}
</script>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui ui-narrow">
<% if(!isDraft) { %>
	<!-- 상세 (제출·승인·반려 건은 수정 불가) -->
	<div class="ui-page-header">
		<h1>봉사 상세</h1>
		<ui:badge text='<%= statusName(vol.getStatus()) %>' tone='<%= Html.statusTone(vol.getStatus()) %>'/>
	</div>
	<% if(!msg.isEmpty()) { %><div class="ui-alert danger" role="alert"><ui:icon name="alert"/><div><%= esc(msg) %></div></div><% } %>
	<% if("REJECTED".equals(vol.getStatus())) { %>
	<div class="ui-alert danger"><ui:icon name="alert"/><div><b>반려 사유</b><%= esc(vol.getRejectReason()) %></div></div>
	<% } %>
	<section class="ui-card">
		<dl class="ui-desc">
			<div><dt>기관명</dt><dd><b><%= esc(vol.getOrg()) %></b></dd></div>
			<div><dt>활동일</dt><dd class="num"><%= esc(vol.getVolDate()) %></dd></div>
			<div><dt>시간</dt><dd class="num"><%= ExportServlet.formatMinutes(vol.getMinutes()) %></dd></div>
			<div><dt>활동 내용</dt><dd><%= esc(vol.getContent()).replace("\n", "<br/>") %></dd></div>
			<div>
				<dt>증빙</dt>
				<dd>
				<% if(files.isEmpty()) { %><span class="muted">없음</span><% } %>
				<% for(VolunteerFileDTO f : files) { %>
					<a class="ui-link" href="<%= ctx %>/volunteer/file?id=<%= f.getId() %>" target="_blank"><%= esc(f.getFileName()) %></a><br/>
				<% } %>
				</dd>
			</div>
		</dl>
		<div class="ui-form-footer">
			<span class="spacer"></span>
			<a class="ui-btn" href="myVolunteers.jsp">목록</a>
			<% if("REJECTED".equals(vol.getStatus())) { %>
			<a class="ui-btn ui-btn-primary" href="volunteerForm.jsp?copy=<%= vol.getId() %>">다시 작성</a>
			<% } %>
		</div>
	</section>
<% } else {
	String tone = overWarn ? "warning" : "임시저장되었습니다.".equals(msg) ? "success" : "danger";
%>
	<!-- 등록 / 임시저장 건 수정 -->
	<div class="ui-page-header">
		<div>
			<h1><%= vol == null ? "봉사 등록" : "봉사 수정" %></h1>
			<p>제출하면 수정할 수 없습니다. 아직 작성 중이라면 임시저장하세요.</p>
		</div>
		<% if(vol != null) { %><ui:badge text="임시저장"/><% } %>
	</div>
	<% if(!msg.isEmpty()) { %><div class="ui-alert <%= tone %>" role="alert"><ui:icon name='<%= "success".equals(tone) ? "check" : "alert" %>'/><div><%= esc(msg) %></div></div><% } %>

	<form class="ui-card" id="volForm" method="post" action="volunteerForm.jsp" enctype="multipart/form-data">
		<input type="hidden" name="action" value=""/>
		<input type="hidden" name="id" value="<%= vol == null ? "" : vol.getId() %>"/>
		<div class="ui-fields">
			<div class="ui-field full">
				<label class="ui-label" for="org">기관명</label>
				<input class="ui-input" type="text" id="org" name="org" maxlength="33" required value="<%= esc(view.getOrg()) %>"/>
			</div>
			<div class="ui-field">
				<label class="ui-label" for="volDate">활동일</label>
				<input class="ui-input" type="text" id="volDate" name="volDate" inputmode="numeric" maxlength="12" autocomplete="off" required
					pattern="<%= DateInput.HTML_PATTERN %>" title="연 월 일 순서로 입력하세요. 예: 2007 09 08" placeholder="예: 2007 09 08" value="<%= esc(view.getVolDate()) %>"/>
			</div>
			<div class="ui-field">
				<label class="ui-label" for="minutes">시간</label>
				<select class="ui-select" id="minutes" name="minutes" required>
					<option value="">선택</option>
					<% for(int m = 30; m <= MAX_DAY_MINUTES; m += 30) { %>
						<option value="<%= m %>" <%= m == view.getMinutes() ? "selected" : "" %>><%= m % 60 == 0 ? String.valueOf(m / 60) : String.valueOf(m / 60.0) %>시간 (<%= ExportServlet.formatMinutes(m) %>)</option>
					<% } %>
				</select>
				<p class="ui-hint">0.5시간 단위로 선택합니다.</p>
			</div>
			<div class="ui-field full">
				<label class="ui-label" for="content">활동 내용</label>
				<textarea class="ui-input ui-textarea" id="content" name="content" maxlength="330"><%= esc(view.getContent()) %></textarea>
			</div>
			<div class="ui-field full">
				<span class="ui-label">증빙</span>
				<% for(VolunteerFileDTO f : files) { %>
					<div class="ui-attached">
						<a class="ui-link" href="<%= ctx %>/volunteer/file?id=<%= f.getId() %>" target="_blank"><%= esc(f.getFileName()) %></a>
						<label><input type="checkbox" class="delFile" name="deleteFileIds" value="<%= f.getId() %>" onchange="refreshFiles()"/> 삭제</label>
					</div>
				<% } %>
				<% for(int i = 0; i < MAX_FILES; i++) { %>
					<div class="ui-upload" style="<%= i >= remain ? "display:none" : "" %>">
						<input type="file" name="files" aria-label="증빙 파일 <%= i + 1 %>" accept=".pdf,.jpg,.jpeg,.png" <%= i >= remain ? "disabled" : "" %>/>
					</div>
				<% } %>
				<p class="ui-hint">사진·PDF (pdf, jpg, jpeg, png), 1개당 10MB, 최대 <%= MAX_FILES %>개. 제출하려면 1개 이상 필요합니다.</p>
			</div>
			<% if(overWarn) { %>
			<label class="ui-check full"><input type="checkbox" name="confirmOver" value="Y"/> 같은 날 8시간을 넘는 것을 확인했고, 그대로 제출합니다.</label>
			<% } %>
		</div>
		<div class="ui-form-footer">
			<% if(vol != null) { %>
			<button class="ui-btn ui-btn-danger" type="button" onclick="doAction('delete')">삭제</button>
			<% } %>
			<span class="spacer"></span>
			<a class="ui-btn ui-btn-ghost" href="myVolunteers.jsp">목록</a>
			<button class="ui-btn" type="button" onclick="doAction('save')">임시저장</button>
			<button class="ui-btn ui-btn-primary" type="button" onclick="doAction('submit')">제출</button>
		</div>
	</form>
<% } %>
</main>

<jsp:include page="../footer.jsp" />
</body>
</html>
