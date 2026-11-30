<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%@ page import="kr.hs.gsm.test.web.UserServlet" %>
<%
	//명단 설정 - 담당: 김지유
	//명단 조회는 HomeServlet(/teacher/settings), 업로드는 UserServlet(/user/import)이 처리한다.
	//화면 조각은 WEB-INF/tags/ui 컴포넌트, 스타일은 css/ui.css

	// ① 서블릿을 거치지 않고 JSP 로 바로 들어오면 /teacher/settings 로 보냄
	@SuppressWarnings("unchecked")
	ArrayList<UserDTO> list = (ArrayList<UserDTO>) request.getAttribute("list");
	if(list == null) {
		String qs = request.getQueryString();
		response.sendRedirect(request.getContextPath() + "/teacher/settings" + (qs == null ? "" : "?" + qs));
		return;
	}
	Integer grade = (Integer) request.getAttribute("grade");
	Integer classNo = (Integer) request.getAttribute("classNo");
	String q = (String) request.getAttribute("q");
	String ctx = request.getContextPath();

	// ② 업로드 결과 (UserServlet 이 세션에 담아 둔 것을 한 번만 보여 줌)
	String msg = (String) session.getAttribute(UserServlet.MSG);
	@SuppressWarnings("unchecked")
	List<String> errors = (List<String>) session.getAttribute(UserServlet.ERRORS);
	session.removeAttribute(UserServlet.MSG);
	session.removeAttribute(UserServlet.ERRORS);
	boolean success = msg != null && (msg.endsWith("등록했습니다.") || msg.endsWith("만들었습니다."));

	// ②-1 방금 발급한 임시 비밀번호 (내려받거나 숨기기 전까지 보여 줌. DB 에는 암호화된 값만 있어 다시 볼 수 없음)
	@SuppressWarnings("unchecked")
	List<String[]> creds = (List<String[]>) session.getAttribute(UserServlet.CREDS);

	request.setAttribute("pageDescription", "학생과 교사 계정을 CSV 파일로 한 번에 등록합니다. 등록된 계정만 로그인할 수 있습니다.");
%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>명단 설정 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
<style>
	.sample { border: 1px solid var(--gray-200); border-radius: var(--radius-sm); overflow-x: auto; margin-top: 16px; }
	.sample table { border-collapse: collapse; width: 100%; font-size: 12px; }
	.sample th { background: var(--gray-50); color: var(--gray-500); font-weight: 600; text-align: left; padding: 6px 10px; border-bottom: 1px solid var(--gray-200); white-space: nowrap; }
	.sample td { padding: 6px 10px; border-bottom: 1px solid var(--gray-200); white-space: nowrap; }
	.sample tr:last-child td { border-bottom: none; }
	.sample .blank { color: var(--gray-400); }
	.rules { margin: 12px 0 0; padding-left: 18px; color: var(--gray-500); font-size: 13px; line-height: 1.7; }
</style>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<ui:pageTitle section="교사" title="명단 설정" description="${pageDescription}"/>
		<div class="ui-page-actions">
		<a class="ui-btn" href="<%= ctx %>/user/template.csv"><ui:icon name="download"/>양식 다운로드</a>
		<button type="button" class="ui-btn ui-btn-primary" data-open="uploadModal"><ui:icon name="upload"/>명단 업로드</button>
		</div>
	</div>

	<% if(msg != null && !success) { %>
	<div class="ui-alert danger" role="alert">
		<ui:icon name="alert"/>
		<div>
			<b><%= Html.esc(msg) %></b>
			<% if(errors != null && !errors.isEmpty()) { %>
			<ul>
				<% for(String e : errors) { %><li><%= Html.esc(e) %></li><% } %>
			</ul>
			<% } %>
			<div class="actions"><button type="button" class="ui-btn ui-btn-sm" data-open="uploadModal">고친 파일 다시 올리기</button></div>
		</div>
	</div>
	<% } %>

	<% if(creds != null && !creds.isEmpty()) { %>
	<section class="ui-card" style="margin-bottom: 20px">
		<div class="ui-card-header">
			<div>
				<h2>임시 비밀번호 <span class="muted" style="font-weight: 500"><%= creds.size() %>명</span></h2>
				<p>학생에게 이메일과 임시 비밀번호를 전해 주세요. 첫 로그인 때 학생이 새 비밀번호를 정합니다. <b>이 화면을 닫으면 다시 볼 수 없으니 지금 내려받으세요.</b></p>
			</div>
			<div class="ui-page-actions">
				<a class="ui-btn ui-btn-primary" href="<%= ctx %>/user/credentials.csv"><ui:icon name="download"/>CSV로 내려받기</a>
				<a class="ui-btn" href="<%= ctx %>/user/credentials/clear">확인했어요(숨기기)</a>
			</div>
		</div>
		<div class="ui-card-body">
			<table class="cred-table">
				<thead><tr><th>이메일(아이디)</th><th>이름</th><th>임시 비밀번호</th></tr></thead>
				<tbody>
				<% for(String[] c : creds) { %>
					<tr><td><%= Html.esc(c[0]) %></td><td><%= Html.esc(c[1]) %></td><td class="pw"><%= Html.esc(c[2]) %></td></tr>
				<% } %>
				</tbody>
			</table>
		</div>
	</section>
	<% } %>

	<section class="ui-card">
		<div class="ui-card-header">
			<div>
				<h2>등록된 학생 <span class="muted" style="font-weight: 500"><%= list.size() %>명</span></h2>
				<p>학년·반을 고르거나 이름·이메일로 찾을 수 있습니다.</p>
			</div>
		</div>
		<div class="ui-card-toolbar">
			<form class="group" method="get" action="<%= ctx %>/teacher/settings" id="filterForm">
				<select class="ui-select" name="grade" aria-label="학년" onchange="this.form.submit()">
					<option value="">전체 학년</option>
					<% for(int g = 1; g <= 3; g++) { %>
					<option value="<%= g %>"<%= grade != null && grade == g ? " selected" : "" %>><%= g %>학년</option>
					<% } %>
				</select>
				<select class="ui-select" name="classNo" aria-label="반" onchange="this.form.submit()">
					<option value="">전체 반</option>
					<% for(int c = 1; c <= 4; c++) { %>
					<option value="<%= c %>"<%= classNo != null && classNo == c ? " selected" : "" %>><%= c %>반</option>
					<% } %>
				</select>
				<div class="ui-search">
					<ui:icon name="search"/>
					<input class="ui-input" type="search" name="q" id="search" value="<%= Html.esc(q) %>" placeholder="이름 또는 이메일" aria-label="이름 또는 이메일"/>
				</div>
			</form>
		</div>

		<% if(list.isEmpty()) { %>
		<ui:empty icon="users" title="등록된 학생이 없습니다" description="양식에 맞춰 명단 파일을 만들어 올려 주세요.">
			<button type="button" class="ui-btn ui-btn-primary" data-open="uploadModal"><ui:icon name="upload"/>명단 업로드</button>
		</ui:empty>
		<% } else { %>
		<div class="ui-table-wrap">
			<table class="ui-table">
				<thead>
					<tr><th>학생</th><th>학년·반·번호</th><th>역할</th><th>등록일</th><th><span class="sr-only">비밀번호</span></th></tr>
				</thead>
				<tbody>
				<% for(UserDTO u : list) {
					request.setAttribute("rowName", u.getName());
					request.setAttribute("rowSub", u.getEmail());
				%>
					<tr data-key="<%= Html.esc((u.getName() + " " + u.getEmail()).toLowerCase()) %>">
						<td><ui:person name="${rowName}" sub="${rowSub}"/></td>
						<td class="num"><%= u.getGrade() %>학년 <%= u.getClassNo() %>반 <%= u.getStudentNo() == null ? "-" : u.getStudentNo() %>번</td>
						<td><ui:badge text="학생" tone="brand"/></td>
						<td class="num muted"><%= Html.esc(u.getCreatedAt() == null ? "" : u.getCreatedAt().substring(0, 10)) %></td>
						<td>
							<form method="post" action="<%= ctx %>/user/reset" onsubmit="return confirm('<%= Html.esc(u.getName()) %> 학생의 임시 비밀번호를 새로 만들까요? 기존 비밀번호는 쓸 수 없게 됩니다.');">
								<input type="hidden" name="id" value="<%= u.getId() %>"/>
								<button class="ui-btn ui-btn-sm" type="submit">비밀번호 재설정</button>
							</form>
						</td>
					</tr>
				<% } %>
				</tbody>
			</table>
			<div id="noMatch" hidden>
				<ui:empty icon="search" title="찾는 학생이 없습니다" description="이름이나 이메일을 다시 확인해 주세요."/>
			</div>
		</div>
		<% } %>
	</section>
</main>

<!-- 업로드 모달 -->
<dialog class="ui-modal" id="uploadModal" aria-labelledby="uploadTitle">
	<form method="post" action="<%= ctx %>/user/import" enctype="multipart/form-data" id="uploadForm">
		<div class="ui-modal-header">
			<div>
				<h2 id="uploadTitle">명단 업로드</h2>
				<p>틀린 줄이 하나라도 있으면 아무도 등록되지 않고, 어느 줄이 틀렸는지 알려 드립니다.</p>
			</div>
			<button type="button" class="ui-btn ui-btn-ghost ui-btn-icon" data-close aria-label="닫기"><ui:icon name="x"/></button>
		</div>
		<div class="ui-modal-body">
			<label class="ui-dropzone" id="drop">
				<input type="file" name="file" accept=".csv" id="file"/>
				<span class="ui-dropzone-icon"><ui:icon name="upload"/></span>
				<span><b>파일 선택</b> 또는 여기에 끌어다 놓기</span>
				<small>CSV UTF-8 파일, 5MB 이하</small>
			</label>
			<div class="ui-file" id="fileInfo">
				<span class="ui-file-icon"><ui:icon name="file"/></span>
				<div><b id="fileName"></b><small id="fileSize"></small></div>
				<button type="button" class="ui-btn ui-btn-ghost ui-btn-icon" id="fileClear" aria-label="파일 지우기"><ui:icon name="x"/></button>
			</div>

			<div class="sample">
				<table>
					<tr><th>email</th><th>name</th><th>role</th><th>grade</th><th>class</th><th>number</th></tr>
					<tr><td>s25001@gsm.hs.kr</td><td>김행복</td><td>STUDENT</td><td>2</td><td>2</td><td>1</td></tr>
					<tr><td>teacher3@gsm.hs.kr</td><td>박선생</td><td>TEACHER</td><td class="blank">비움</td><td class="blank">비움</td><td class="blank">비움</td></tr>
				</table>
			</div>
			<ul class="rules">
				<li>엑셀에서 작성한 뒤 <b>CSV UTF-8 (쉼표로 분리)</b>로 저장하세요.</li>
				<li>첫 줄 제목은 위 표와 똑같이 둡니다. 이미 등록된 이메일은 넣지 않습니다.</li>
			</ul>
		</div>
		<div class="ui-modal-footer">
			<button type="button" class="ui-btn" data-close>취소</button>
			<button type="submit" class="ui-btn ui-btn-primary" id="submitBtn" disabled>등록하기</button>
		</div>
	</form>
</dialog>

<% if(success) { %>
<div class="ui-toast" role="status" id="toast"><ui:icon name="check"/><%= Html.esc(msg) %></div>
<% } %>

<jsp:include page="../footer.jsp" />

<script>
	(function() {
		//모달 열기·닫기
		var modal = document.getElementById("uploadModal");
		document.querySelectorAll("[data-open]").forEach(function(b) {
			b.addEventListener("click", function() { modal.showModal(); });
		});
		modal.querySelectorAll("[data-close]").forEach(function(b) {
			b.addEventListener("click", function() { modal.close(); });
		});
		modal.addEventListener("click", function(e) { if(e.target === modal) modal.close(); });	//바깥 누르면 닫기

		//파일 선택·끌어다 놓기
		var drop = document.getElementById("drop"), file = document.getElementById("file");
		var info = document.getElementById("fileInfo"), btn = document.getElementById("submitBtn");
		function showFile() {
			var f = file.files[0];
			var ok = f && /\.csv$/i.test(f.name);
			info.classList.toggle("is-visible", !!f);
			drop.style.display = f ? "none" : "";
			if(f) {
				document.getElementById("fileName").textContent = f.name;
				document.getElementById("fileSize").textContent = ok ? Math.max(1, Math.round(f.size / 1024)) + "KB" : "CSV 파일만 올릴 수 있습니다";
			}
			btn.disabled = !ok;
		}
		file.addEventListener("change", showFile);
		document.getElementById("fileClear").addEventListener("click", function() { file.value = ""; showFile(); });
		["dragenter", "dragover"].forEach(function(t) { drop.addEventListener(t, function() { drop.classList.add("is-over"); }); });
		["dragleave", "drop"].forEach(function(t) { drop.addEventListener(t, function() { drop.classList.remove("is-over"); }); });
		document.getElementById("uploadForm").addEventListener("submit", function() {
			btn.disabled = true;
			btn.textContent = "등록하는 중...";
		});

		//이름·이메일 바로 찾기 (Enter 는 서버 검색)
		var search = document.getElementById("search");
		var rows = document.querySelectorAll(".ui-table tbody tr");
		search.addEventListener("input", function() {
			var key = this.value.trim().toLowerCase(), shown = 0;
			rows.forEach(function(r) {
				var hit = key === "" || r.getAttribute("data-key").indexOf(key) >= 0;
				r.hidden = !hit;
				if(hit) shown++;
			});
			var none = document.getElementById("noMatch");
			if(none) none.hidden = shown > 0;
		});

		//성공 알림은 4초 뒤 사라짐
		var toast = document.getElementById("toast");
		if(toast) setTimeout(function() { toast.classList.add("is-hiding"); setTimeout(function() { toast.remove(); }, 300); }, 4000);
	})();
</script>
</body>
</html>
