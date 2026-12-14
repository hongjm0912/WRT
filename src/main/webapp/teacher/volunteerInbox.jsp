<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="kr.hs.gsm.test.web.DateInput" %>
<%@ page import="java.time.LocalDate" %>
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
<%@ page import="kr.hs.gsm.test.web.Html" %>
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

	// ② 승인·반려·승인 취소 처리 (POST)
	//   approve: 제출됨 → 승인 / reject: 제출됨 → 반려 / cancel: 승인 → 반려 (승인 취소, 사유 필수)
	String action = request.getParameter("action");
	String msg = "";
	if("POST".equals(request.getMethod()) && ("approve".equals(action) || "reject".equals(action) || "cancel".equals(action))) {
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
			msg = "승인 " + result + "건 완료" + (ids.size() > result ? " / 처리 안 됨 " + (ids.size() - result) + "건 (제출됨 상태가 아닌 기록)" : "");
		} else if(!has(rejectReason)) {
			msg = ("cancel".equals(action) ? "승인 취소" : "반려") + " 사유를 입력하세요.";
		} else if(rejectReason.trim().getBytes(StandardCharsets.UTF_8).length > 500) {
			msg = "사유가 너무 깁니다. (한글 160자 이내)";
		} else if("reject".equals(action)) {
			int result = dao.bulkReject(ids, loginUser.getId(), rejectReason);
			msg = "반려 " + result + "건 완료" + (ids.size() > result ? " / 처리 안 됨 " + (ids.size() - result) + "건 (제출됨 상태가 아닌 기록)" : "");
		} else {
			int result = dao.cancelApproval(ids, loginUser.getId(), rejectReason);
			msg = "승인 취소 " + result + "건 완료" + (ids.size() > result ? " / 처리 안 됨 " + (ids.size() - result) + "건 (승인 상태가 아닌 기록)" : "");
		}
	}

	// ③ 필터 → 목록 조회 (status 기본값 SUBMITTED, 빈 값이면 전체)
	Map<String, String> filter = new LinkedHashMap<String, String>();
	for(String key : FILTERS) filter.put(key, request.getParameter(key));
	if(filter.get("status") == null) filter.put("status", "SUBMITTED");

	//기간은 직접 입력: 맞으면 YYYY-MM-DD 로 바꾸고, 틀리면 그 조건은 빼고 알려 준다
	List<String> warnings = new ArrayList<String>();
	Map<String, String> dates = new LinkedHashMap<String, String>();
	for(String key : new String[] {"fromDate", "toDate"}) {
		String raw = filter.get(key);
		if(!has(raw)) continue;
		LocalDate parsed = DateInput.parse(raw);
		if(parsed == null) {
			warnings.add(("fromDate".equals(key) ? "시작일" : "종료일") + "은 2007 09 08 처럼 입력하세요. (이 조건은 빼고 검색했습니다)");
		} else {
			filter.put(key, parsed.toString());
			dates.put(key, parsed.toString());
		}
	}
	if(dates.size() == 2 && dates.get("fromDate").compareTo(dates.get("toDate")) > 0) warnings.add("시작일이 종료일보다 늦습니다.");
	Integer min = toInt(filter.get("minMinutes")), max = toInt(filter.get("maxMinutes"));
	if(min != null && max != null && min > max) warnings.add("최소 시간이 최대 시간보다 큽니다.");

	VolunteerSearchDTO search = new VolunteerSearchDTO();
	search.setGrade(toInt(filter.get("grade")));
	search.setClassNo(toInt(filter.get("classNo")));
	search.setStatus(filter.get("status"));
	search.setFrom(dates.get("fromDate"));
	search.setTo(dates.get("toDate"));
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

	//확인창에 보여 줄 조회 조건 (예: "2학년, 상태=제출됨")
	String conditionText = chips.isEmpty() ? "전체" : String.join(", ", chips.values());
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>봉사 승인함 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/ui.css">
<script>
	function toggleAll(checked) {
		var boxes = document.getElementsByName("volIds");
		for(var i = 0; i < boxes.length; i++) {
			if(!boxes[i].disabled) boxes[i].checked = checked;
		}
	}
	//선택한 기록 수 (status 를 주면 그 상태인 것만)
	function checkedCount(status) {
		var boxes = document.getElementsByName("volIds"), n = 0;
		for(var i = 0; i < boxes.length; i++) {
			if(boxes[i].checked && (!status || boxes[i].getAttribute("data-status") == status)) n++;
		}
		return n;
	}
	//approve: 제출됨 → 승인 / reject: 제출됨 → 반려 / cancel: 승인 → 반려 (승인 취소)
	function doAction(action) {
		var form = document.getElementById("actionForm");
		var n = checkedCount();
		if(n == 0) { alert("처리할 봉사 기록을 선택하세요."); return false; }
		if(n > <%= MAX_BULK %>) { alert("한 번에 최대 <%= MAX_BULK %>건까지 처리할 수 있습니다."); return false; }

		var label = { approve: "승인", reject: "반려", cancel: "승인 취소" }[action];
		var target = checkedCount(action == "cancel" ? "APPROVED" : "SUBMITTED");
		if(target == 0) {
			alert(action == "cancel" ? "승인 취소는 '승인' 상태인 기록만 할 수 있습니다."
					: (action == "approve" ? "승인은" : "반려는") + " '제출됨' 상태인 기록만 할 수 있습니다.");
			return false;
		}
		var reason = form.elements["rejectReason"];
		if(action != "approve" && reason.value.trim() == "") { alert(label + " 사유를 입력하세요."); reason.focus(); return false; }

		//확인창: 대상 건수·조회 조건 (사양서 "확인 모달")
		var text = label + " 대상 " + target + "건" + (n > target ? " (선택 " + n + "건 중, 나머지 " + (n - target) + "건은 처리 안 됨)" : "")
				 + "\n조회 조건: " + form.getAttribute("data-condition");
		if(action != "approve") text += "\n사유: " + reason.value.trim();
		if(action == "cancel") text += "\n\n승인된 시간이 학생 누적에서 빠지고 '반려'로 바뀝니다.";
		if(!confirm(text + "\n\n진행할까요?")) return false;

		form.elements["action"].value = action;
		form.submit();
		return false;
	}
</script>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<ui:pageTitle section="교사" title="봉사 승인함" description="학생이 제출한 봉사 기록을 확인하고 승인하거나 반려합니다."/>
	</div>
	<% for(String warning : warnings) { %>
	<div class="ui-alert warning" role="alert"><ui:icon name="alert"/><div><b><%= esc(warning) %></b></div></div>
	<% } %>
	<% if(!msg.isEmpty()) {
		boolean ok = msg.contains("완료");
	%>
	<div class="ui-alert <%= ok ? "success" : "danger" %>" role="alert"><ui:icon name='<%= ok ? "check" : "alert" %>'/><div><b><%= esc(msg) %></b></div></div>
	<% } %>

	<!-- 필터 -->
	<form class="ui-card ui-filters" method="get" action="volunteerInbox.jsp">
		<div class="ui-field">
			<label class="ui-label" for="grade">학년</label>
			<select class="ui-select" id="grade" name="grade">
				<option value="">전체</option>
				<% for(int g = 1; g <= 3; g++) { %>
					<option value="<%= g %>" <%= String.valueOf(g).equals(filter.get("grade")) ? "selected" : "" %>><%= g %>학년</option>
				<% } %>
			</select>
		</div>
		<div class="ui-field">
			<label class="ui-label" for="classNo">반</label>
			<select class="ui-select" id="classNo" name="classNo">
				<option value="">전체</option>
				<% for(int c = 1; c <= 4; c++) { %>
					<option value="<%= c %>" <%= String.valueOf(c).equals(filter.get("classNo")) ? "selected" : "" %>><%= c %>반</option>
				<% } %>
			</select>
		</div>
		<div class="ui-field">
			<label class="ui-label" for="status">상태</label>
			<select class="ui-select" id="status" name="status">
				<option value="">전체</option>
				<% for(String s : new String[]{"SUBMITTED", "APPROVED", "REJECTED"}) { %>
					<option value="<%= s %>" <%= s.equals(filter.get("status")) ? "selected" : "" %>><%= statusName(s) %></option>
				<% } %>
			</select>
		</div>
		<div class="ui-field">
			<label class="ui-label" for="hasFile">증빙</label>
			<select class="ui-select" id="hasFile" name="hasFile">
				<option value="">전체</option>
				<option value="Y" <%= "Y".equals(filter.get("hasFile")) ? "selected" : "" %>>있음</option>
				<option value="N" <%= "N".equals(filter.get("hasFile")) ? "selected" : "" %>>없음</option>
			</select>
		</div>
		<div class="ui-field wide">
			<span class="ui-label">기간</span>
			<div class="ui-range">
				<input class="ui-input" type="text" name="fromDate" aria-label="시작일" inputmode="numeric" maxlength="12" autocomplete="off" pattern="<%= DateInput.HTML_PATTERN %>" title="예: 2007 09 08" placeholder="2007 09 08" value="<%= esc(filter.get("fromDate")) %>"/> ~
				<input class="ui-input" type="text" name="toDate" aria-label="종료일" inputmode="numeric" maxlength="12" autocomplete="off" pattern="<%= DateInput.HTML_PATTERN %>" title="예: 2007 09 08" placeholder="2007 09 08" value="<%= esc(filter.get("toDate")) %>"/>
			</div>
		</div>
		<div class="ui-field wide">
			<label class="ui-label" for="orgFilter">기관명</label>
			<input class="ui-input" type="text" id="orgFilter" name="org" value="<%= esc(filter.get("org")) %>"/>
		</div>
		<div class="ui-field wide">
			<span class="ui-label">시간(분)</span>
			<div class="ui-range">
				<input class="ui-input" type="number" name="minMinutes" aria-label="최소 시간(분)" min="0" step="30" value="<%= esc(filter.get("minMinutes")) %>"/> ~
				<input class="ui-input" type="number" name="maxMinutes" aria-label="최대 시간(분)" min="0" step="30" value="<%= esc(filter.get("maxMinutes")) %>"/>
			</div>
		</div>
		<div class="submit wide"><button class="ui-btn ui-btn-primary" type="submit"><ui:icon name="search"/>조회</button></div>
	</form>

	<!-- 적용 조건 칩 -->
	<div class="ui-chips">
		<span>조회 결과 <b><%= list.size() %></b>건</span>
		<% for(Map.Entry<String, String> chip : chips.entrySet()) { %>
			<span class="ui-chip"><%= esc(chip.getValue()) %> <a href="<%= esc(link(filter, chip.getKey(), "")) %>" aria-label="<%= esc(chip.getValue()) %> 조건 해제"><ui:icon name="x"/></a></span>
		<% } %>
	</div>

	<div class="inbox-grid">
		<!-- 목록 표 + 일괄 승인·반려 -->
		<form class="ui-card" id="actionForm" method="post" action="<%= esc(selfUrl) %>" data-condition="<%= esc(conditionText) %>">
			<input type="hidden" name="action" value=""/>
			<div class="ui-card-toolbar" style="border-top: none">
				<div class="group">
					<button class="ui-btn ui-btn-sm" type="button" onclick="toggleAll(true)">결과 전체 선택</button>
					<button class="ui-btn ui-btn-sm ui-btn-ghost" type="button" onclick="toggleAll(false)">선택 해제</button>
				</div>
				<button class="ui-btn ui-btn-sm ui-btn-primary" type="button" onclick="doAction('approve')">일괄 승인</button>
			</div>
			<% if(list.isEmpty()) { %>
			<ui:empty icon="inbox" title="조회된 봉사 기록이 없습니다" description="조건을 바꿔서 다시 조회해 보세요."/>
			<% } else { %>
			<div class="ui-table-wrap">
			<table class="ui-table">
				<thead>
				<tr>
					<th><input type="checkbox" onclick="toggleAll(this.checked)" title="전체 선택" aria-label="전체 선택"/></th>
					<th>학생</th>
					<th>기관명·봉사일</th>
					<th>시간</th>
					<th>증빙</th>
					<th>상태</th>
					<th><span class="sr-only">미리보기</span></th>
				</tr>
				</thead>
				<tbody>
				<% for(VolunteerDTO v : list) {
					boolean submitted = "SUBMITTED".equals(v.getStatus());
					boolean selectable = submitted || "APPROVED".equals(v.getStatus());	//승인 건은 승인 취소용으로 선택 가능
					String studentNo = (v.getGrade() == null ? "-" : v.getGrade() + "-" + v.getClassNo() + "-"
							+ String.format("%02d", v.getStudentNo() == null ? 0 : v.getStudentNo()));
				%>
				<tr class="<%= submitted ? "" : "is-done" %><%= previewId != null && previewId == v.getId() ? " is-selected" : "" %>">
					<td><input type="checkbox" name="volIds" value="<%= v.getId() %>" data-status="<%= esc(v.getStatus()) %>" aria-label="<%= esc(v.getStudentName()) %> 선택" <%= selectable ? "" : "disabled" %>/></td>
					<td><ui:person name='<%= v.getStudentName() %>' sub='<%= studentNo %>'/></td>
					<td><b class="org" title="<%= esc(v.getOrg()) %>"><%= esc(v.getOrg()) %></b><small class="muted num"><%= v.getVolDate() %></small></td>
					<td class="num"><%= formatMinutes(v.getMinutes()) %></td>
					<td class="num muted"><%= v.getFileCount() %>개</td>
					<td>
						<ui:badge text='<%= statusName(v.getStatus()) %>' tone='<%= Html.statusTone(v.getStatus()) %>'/>
						<% if("REJECTED".equals(v.getStatus())) { %><span class="ui-reason"><%= esc(v.getRejectReason()) %></span><% } %>
					</td>
					<td class="right"><a class="ui-btn ui-btn-sm" href="<%= esc(link(filter, "preview", String.valueOf(v.getId()))) %>">보기</a></td>
				</tr>
				<% } %>
				</tbody>
			</table>
			</div>
			<% } %>
			<div class="ui-card-toolbar">
				<label class="ui-label" for="rejectReason" style="margin: 0">사유</label>
				<input class="ui-input bulk-reason" type="text" id="rejectReason" name="rejectReason" maxlength="160" placeholder="반려·승인 취소 시 필수"/>
				<button class="ui-btn ui-btn-danger" type="button" onclick="doAction('reject')">반려</button>
				<button class="ui-btn ui-btn-danger ui-btn-ghost" type="button" onclick="doAction('cancel')" title="승인된 기록을 반려로 되돌립니다">승인 취소</button>
			</div>
		</form>

		<!-- 증빙 미리보기 -->
		<aside class="ui-card inbox-preview">
			<div class="ui-card-header"><h2>증빙 미리보기</h2></div>
			<% if(preview == null) { %>
			<ui:empty icon="file" title="선택한 기록이 없습니다" description="목록에서 [보기]를 누르세요."/>
			<% } else { %>
			<div class="ui-card-body">
				<b><%= esc(preview.getStudentName()) %> · <%= esc(preview.getOrg()) %></b>
				<div class="muted num"><%= preview.getVolDate() %> · <%= formatMinutes(preview.getMinutes()) %></div>
				<p style="overflow-wrap: anywhere"><%= esc(preview.getContent()) %></p>
				<% if(files.isEmpty()) { %>
				<p class="muted">첨부된 증빙이 없습니다.</p>
				<% } %>
				<% for(VolunteerFileDTO f : files) {
					String src = request.getContextPath() + "/volunteer/file?id=" + f.getId();
					boolean pdf = f.getFileName() != null && f.getFileName().toLowerCase().endsWith(".pdf");
				%>
					<p><a class="ui-link" href="<%= src %>" target="_blank"><%= esc(f.getFileName()) %></a></p>
					<% if(pdf) { %>
						<iframe src="<%= src %>" title="<%= esc(f.getFileName()) %>"></iframe>
					<% } else { %>
						<img src="<%= src %>" alt="<%= esc(f.getFileName()) %>"/>
					<% } %>
				<% } %>
			</div>
			<% } %>
		</aside>
	</div>
</main>

<jsp:include page="../footer.jsp" />
</body>
</html>
