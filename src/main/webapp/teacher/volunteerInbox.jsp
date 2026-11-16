<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="java.nio.charset.StandardCharsets" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDAO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerFileDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerSearchDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%!
	//화면 2 봉사 승인함 (V-02, V-04) - 담당: 홍지민
	static final int MAX_BULK = 500;	//일괄 처리 최대 건수 (규칙 4)
	static final String[] FILTERS = {"grade", "classNo", "status", "fromDate", "toDate", "org", "minMinutes", "maxMinutes", "hasFile"};

	//HTML 출력용 escape
	static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}

	static Integer toInt(String value) {
		if(value == null || value.isBlank()) return null;
		try { return Integer.valueOf(value.trim()); } catch (NumberFormatException e) { return null; }
	}

	static boolean has(String value) {
		return value != null && !value.isBlank();
	}

	//분 → "2시간 30분"
	static String formatMinutes(int minutes) {
		int h = minutes / 60, m = minutes % 60;
		if(h == 0) return m + "분";
		return m == 0 ? h + "시간" : h + "시간 " + m + "분";
	}

	//상태 코드 치환
	static String statusName(String status) {
		if("DRAFT".equals(status)) return "임시저장";
		if("SUBMITTED".equals(status)) return "제출됨";
		if("APPROVED".equals(status)) return "승인";
		if("REJECTED".equals(status)) return "반려";
		return status;
	}

	//현재 필터에서 key 값만 바꾼 주소 (value 가 "" 이면 그 조건 해제)
	static String link(Map<String, String> filter, String key, String value) {
		StringBuilder sb = new StringBuilder("volunteerInbox.jsp?");
		for(Map.Entry<String, String> e : filter.entrySet()) {
			String v = e.getKey().equals(key) ? value : e.getValue();
			if(v == null) continue;
			sb.append(e.getKey()).append('=').append(URLEncoder.encode(v, StandardCharsets.UTF_8)).append('&');
		}
		if(key.equals("preview")) sb.append("preview=").append(value).append('&');
		return sb.substring(0, sb.length() - 1);
	}
%>
<%
	// ① 로그인·역할 확인 (교사만)
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser == null || !ApiServlet.ROLE_TEACHER.equals(loginUser.getRole())) {
		response.sendRedirect(request.getContextPath() + "/index.jsp");
		return;
	}
	request.setCharacterEncoding("UTF-8");
	VolunteerDAO dao = new VolunteerDAO();

	// ② 승인·반려 처리 (POST)
	String action = request.getParameter("action");
	String msg = "";
	if("POST".equals(request.getMethod()) && ("approve".equals(action) || "reject".equals(action))) {
		List<Long> ids = new ArrayList<Long>();
		String[] volIds = request.getParameterValues("volIds");
		if(volIds != null) {
			for(String id : volIds) {
				try { ids.add(Long.valueOf(id)); } catch (NumberFormatException e) { }
			}
		}
		String rejectReason = request.getParameter("rejectReason");

		if(ids.isEmpty()) {
			msg = "처리할 봉사 기록을 선택하세요.";
		} else if(ids.size() > MAX_BULK) {
			msg = "한 번에 최대 " + MAX_BULK + "건까지 처리할 수 있습니다. (선택 " + ids.size() + "건)";
		} else if("approve".equals(action)) {
			int result = dao.bulkApprove(ids, loginUser.getId());
			msg = "승인 " + result + "건 완료" + (ids.size() > result ? " / 처리 안 됨 " + (ids.size() - result) + "건 (이미 처리된 기록)" : "");
		} else if(!has(rejectReason)) {
			msg = "반려 사유를 입력하세요.";
		} else {
			int result = dao.bulkReject(ids, loginUser.getId(), rejectReason);
			msg = "반려 " + result + "건 완료" + (ids.size() > result ? " / 처리 안 됨 " + (ids.size() - result) + "건 (이미 처리된 기록)" : "");
		}
	}

	// ③ 필터 → 목록 조회 (status 기본값 SUBMITTED, 빈 값이면 전체)
	Map<String, String> filter = new LinkedHashMap<String, String>();
	for(String key : FILTERS) filter.put(key, request.getParameter(key));
	if(filter.get("status") == null) filter.put("status", "SUBMITTED");

	VolunteerSearchDTO search = new VolunteerSearchDTO();
	search.setGrade(toInt(filter.get("grade")));
	search.setClassNo(toInt(filter.get("classNo")));
	search.setStatus(filter.get("status"));
	search.setFrom(filter.get("fromDate"));
	search.setTo(filter.get("toDate"));
	search.setOrg(filter.get("org"));
	search.setMinMinutes(toInt(filter.get("minMinutes")));
	search.setMaxMinutes(toInt(filter.get("maxMinutes")));
	if("Y".equals(filter.get("hasFile"))) search.setHasFile(true);
	if("N".equals(filter.get("hasFile"))) search.setHasFile(false);
	ArrayList<VolunteerDTO> list = dao.getVolunteerList(search);

	// ④ 증빙 미리보기
	VolunteerDTO preview = null;
	ArrayList<VolunteerFileDTO> files = new ArrayList<VolunteerFileDTO>();
	Integer previewId = toInt(request.getParameter("preview"));
	if(previewId != null) {
		preview = dao.getVolunteer(previewId);
		if(preview != null) files = dao.getFileList(previewId);
	}

	// ⑤ 적용 조건 칩
	Map<String, String> chips = new LinkedHashMap<String, String>();
	if(has(filter.get("grade"))) chips.put("grade", filter.get("grade") + "학년");
	if(has(filter.get("classNo"))) chips.put("classNo", filter.get("classNo") + "반");
	if(has(filter.get("status"))) chips.put("status", "상태=" + statusName(filter.get("status")));
	if(has(filter.get("fromDate"))) chips.put("fromDate", filter.get("fromDate") + " 부터");
	if(has(filter.get("toDate"))) chips.put("toDate", filter.get("toDate") + " 까지");
	if(has(filter.get("org"))) chips.put("org", "기관=" + filter.get("org"));
	if(has(filter.get("minMinutes"))) chips.put("minMinutes", filter.get("minMinutes") + "분 이상");
	if(has(filter.get("maxMinutes"))) chips.put("maxMinutes", filter.get("maxMinutes") + "분 이하");
	if(has(filter.get("hasFile"))) chips.put("hasFile", "Y".equals(filter.get("hasFile")) ? "증빙 있음" : "증빙 없음");

	String selfUrl = link(filter, "preview", previewId == null ? null : String.valueOf(previewId));
	if(previewId == null) selfUrl = link(filter, "", null);
%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>봉사 승인함</title>
<style>
	.chip { display: inline-block; border: 1px solid gray; border-radius: 10px; padding: 2px 8px; margin: 2px; }
	.chip a { text-decoration: none; color: red; }
	.disabled { color: gray; }
</style>
<script>
	function toggleAll(checked) {
		var boxes = document.getElementsByName("volIds");
		for(var i = 0; i < boxes.length; i++) {
			if(!boxes[i].disabled) boxes[i].checked = checked;
		}
	}
	function checkedCount() {
		var boxes = document.getElementsByName("volIds"), n = 0;
		for(var i = 0; i < boxes.length; i++) if(boxes[i].checked) n++;
		return n;
	}
	function doAction(action) {
		var form = document.getElementById("actionForm");
		var n = checkedCount();
		if(n == 0) { alert("처리할 봉사 기록을 선택하세요."); return false; }
		if(n > <%= MAX_BULK %>) { alert("한 번에 최대 <%= MAX_BULK %>건까지 처리할 수 있습니다."); return false; }
		if(action == "reject") {
			var reason = form.elements["rejectReason"];
			if(reason.value.trim() == "") { alert("반려 사유를 입력하세요."); reason.focus(); return false; }
			if(!confirm(n + "건을 반려합니다.\n사유: " + reason.value)) return false;
		} else {
			if(!confirm(n + "건을 승인합니다.")) return false;
		}
		form.elements["action"].value = action;
		form.submit();
		return false;
	}
</script>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<section style="padding-bottom: 100px">
	<div align="center">
		<h3>[봉사 승인함]</h3>
		<% if(!msg.isEmpty()) { %>
			<p><b><%= esc(msg) %></b></p>
		<% } %>
	</div>

	<!-- 필터 -->
	<form method="get" action="volunteerInbox.jsp">
		<table border="1" align="center" style="width: 95%">
			<tr>
				<th>학년</th>
				<td>
					<select name="grade">
						<option value="">전체</option>
						<% for(int g = 1; g <= 3; g++) { %>
							<option value="<%= g %>" <%= String.valueOf(g).equals(filter.get("grade")) ? "selected" : "" %>><%= g %>학년</option>
						<% } %>
					</select>
				</td>
				<th>반</th>
				<td>
					<select name="classNo">
						<option value="">전체</option>
						<% for(int c = 1; c <= 4; c++) { %>
							<option value="<%= c %>" <%= String.valueOf(c).equals(filter.get("classNo")) ? "selected" : "" %>><%= c %>반</option>
						<% } %>
					</select>
				</td>
				<th>상태</th>
				<td>
					<select name="status">
						<option value="">전체</option>
						<% for(String s : new String[]{"SUBMITTED", "APPROVED", "REJECTED"}) { %>
							<option value="<%= s %>" <%= s.equals(filter.get("status")) ? "selected" : "" %>><%= statusName(s) %></option>
						<% } %>
					</select>
				</td>
				<th>증빙</th>
				<td>
					<select name="hasFile">
						<option value="">전체</option>
						<option value="Y" <%= "Y".equals(filter.get("hasFile")) ? "selected" : "" %>>있음</option>
						<option value="N" <%= "N".equals(filter.get("hasFile")) ? "selected" : "" %>>없음</option>
					</select>
				</td>
			</tr>
			<tr>
				<th>기간</th>
				<td colspan="3">
					<input type="date" name="fromDate" value="<%= esc(filter.get("fromDate")) %>"/> ~
					<input type="date" name="toDate" value="<%= esc(filter.get("toDate")) %>"/>
				</td>
				<th>기관명</th>
				<td><input type="text" name="org" value="<%= esc(filter.get("org")) %>"/></td>
				<th>시간(분)</th>
				<td>
					<input type="number" name="minMinutes" min="0" step="30" style="width: 70px" value="<%= esc(filter.get("minMinutes")) %>"/> ~
					<input type="number" name="maxMinutes" min="0" step="30" style="width: 70px" value="<%= esc(filter.get("maxMinutes")) %>"/>
					<input type="submit" value="조회"/>
				</td>
			</tr>
		</table>
	</form>

	<!-- 적용 조건 칩 -->
	<div style="width: 95%; margin: 5px auto">
		적용 조건:
		<% if(chips.isEmpty()) { %>없음 (전체)<% } %>
		<% for(Map.Entry<String, String> chip : chips.entrySet()) { %>
			<span class="chip">[<%= esc(chip.getValue()) %> <a href="<%= esc(link(filter, chip.getKey(), "")) %>">×</a>]</span>
		<% } %>
		&nbsp; 조회 결과 <b><%= list.size() %></b>건
	</div>

	<table align="center" style="width: 95%">
		<tr valign="top">
			<td style="width: 65%">
				<!-- 목록 표 + 일괄 승인·반려 -->
				<form id="actionForm" method="post" action="<%= esc(selfUrl) %>">
					<input type="hidden" name="action" value=""/>
					<table border="1" style="text-align: center; width: 100%">
						<tr>
							<th><input type="checkbox" onclick="toggleAll(this.checked)" title="전체 선택"/></th>
							<th>학번</th>
							<th>이름</th>
							<th>기관명</th>
							<th>봉사일</th>
							<th>시간</th>
							<th>증빙</th>
							<th>상태</th>
							<th>미리보기</th>
						</tr>
						<% if(list.isEmpty()) { %>
						<tr><td colspan="9">조회된 봉사 기록이 없습니다.</td></tr>
						<% } %>
						<% for(VolunteerDTO v : list) {
							boolean submitted = "SUBMITTED".equals(v.getStatus());
							String studentNo = (v.getGrade() == null ? "-" : v.getGrade() + "-" + v.getClassNo() + "-"
									+ String.format("%02d", v.getStudentNo() == null ? 0 : v.getStudentNo()));
						%>
						<tr class="<%= submitted ? "" : "disabled" %>" <%= previewId != null && previewId == v.getId() ? "style=\"background-color: lightyellow\"" : "" %>>
							<td><input type="checkbox" name="volIds" value="<%= v.getId() %>" <%= submitted ? "" : "disabled" %>/></td>
							<td><%= studentNo %></td>
							<td><%= esc(v.getStudentName()) %></td>
							<td><%= esc(v.getOrg()) %></td>
							<td><%= v.getVolDate() %></td>
							<td><%= formatMinutes(v.getMinutes()) %></td>
							<td><%= v.getFileCount() %></td>
							<td>
								<%= statusName(v.getStatus()) %>
								<% if("REJECTED".equals(v.getStatus())) { %><br/><small>(<%= esc(v.getRejectReason()) %>)</small><% } %>
							</td>
							<td><a href="<%= esc(link(filter, "preview", String.valueOf(v.getId()))) %>">보기</a></td>
						</tr>
						<% } %>
					</table>
					<p>
						<input type="button" value="결과 전체 선택" onclick="toggleAll(true)"/>
						<input type="button" value="선택 해제" onclick="toggleAll(false)"/>
						&nbsp;&nbsp;
						<input type="button" value="일괄 승인" onclick="doAction('approve')"/>
						&nbsp;&nbsp;
						반려 사유 <input type="text" name="rejectReason" maxlength="500" style="width: 250px"/>
						<input type="button" value="반려" onclick="doAction('reject')"/>
					</p>
				</form>
			</td>
			<td style="width: 35%">
				<!-- 증빙 미리보기 -->
				<table border="1" style="width: 100%">
					<tr><th>증빙 미리보기</th></tr>
					<tr>
						<td>
						<% if(preview == null) { %>
							목록에서 [보기]를 누르세요.
						<% } else { %>
							<b><%= esc(preview.getStudentName()) %></b> · <%= esc(preview.getOrg()) %> · <%= preview.getVolDate() %> · <%= formatMinutes(preview.getMinutes()) %><br/>
							<small><%= esc(preview.getContent()) %></small>
							<hr/>
							<% if(files.isEmpty()) { %>
								첨부된 증빙이 없습니다.
							<% } %>
							<% for(VolunteerFileDTO f : files) {
								String src = request.getContextPath() + "/volunteer/file?id=" + f.getId();
								boolean pdf = f.getFileName() != null && f.getFileName().toLowerCase().endsWith(".pdf");
							%>
								<p><a href="<%= src %>" target="_blank"><%= esc(f.getFileName()) %></a></p>
								<% if(pdf) { %>
									<iframe src="<%= src %>" style="width: 100%; height: 400px"></iframe>
								<% } else { %>
									<img src="<%= src %>" alt="<%= esc(f.getFileName()) %>" style="max-width: 100%"/>
								<% } %>
							<% } %>
						<% } %>
						</td>
					</tr>
				</table>
			</td>
		</tr>
	</table>
</section>

<jsp:include page="../footer.jsp" />
</body>
</html>
