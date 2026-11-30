<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%!
	//화면 로그인 - 담당: 류수연
	static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}
%>
<%
	String ctx = request.getContextPath();

	// ① 이미 로그인했으면 역할별 홈으로
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser != null) {
		response.sendRedirect(ctx + (ApiServlet.ROLE_TEACHER.equals(loginUser.getRole())
				? "/teacher/volunteerInbox.jsp" : "/student/home.jsp"));
		return;
	}

	String clientId = application.getInitParameter("GOOGLE_CLIENT_ID");
	String domain = application.getInitParameter("ALLOWED_DOMAIN");
	boolean devMode = "true".equalsIgnoreCase(application.getInitParameter("AUTH_DEV_MODE"));
	boolean googleReady = clientId != null && !clientId.isBlank();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>로그인 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
<% if(googleReady) { %>
<script src="https://accounts.google.com/gsi/client" async defer></script>
<% } %>
</head>
<body>
<main class="ui login">
	<div class="ui-card">
		<div class="login-mascot"><ui:mascot size="84"/></div>
		<div class="login-logo">
			<span class="login-name">vscode</span>
		</div>
		<p class="lead">봉사 시간 기록부터 승인까지, 한 곳에서</p>

		<% if(request.getParameter("error") != null) { %>
		<div class="ui-alert danger" role="alert"><ui:icon name="alert"/><div><%= esc(request.getParameter("error")) %></div></div>
		<% } %>
		<a class="ui-btn ui-btn-dark ui-btn-block login-dg" href="<%= ctx %>/auth/datagsm">
			<img class="dg-mark" src="<%= ctx %>/img/datagsm.png" alt="" width="28" height="28"/>
			DataGSM으로 로그인
		</a>

		<div class="login-or"><span>또는 이메일로 로그인</span></div>
		<form class="pw-form" onsubmit="return pwLogin(event)">
			<label class="sr-only" for="pwEmail">이메일</label>
			<input class="ui-input" type="email" id="pwEmail" placeholder="이메일 (예: s25001@gsm.hs.kr)" autocomplete="username" required/>
			<label class="sr-only" for="pwPass">비밀번호</label>
			<input class="ui-input" type="password" id="pwPass" placeholder="비밀번호" autocomplete="current-password" required/>
			<button class="ui-btn ui-btn-block" type="submit">로그인</button>
			<p class="ui-hint">선생님이 등록해 준 이메일과 임시 비밀번호로 처음 로그인해요.</p>
		</form>

		<% if(googleReady) { %>
		<div id="google-btn"></div>
		<% } %>
		<div id="msg" role="alert"></div>

		<% if(devMode) { %>
		<div class="dev">
			<label class="ui-label" for="devEmail">개발용 로그인 (AUTH_DEV_MODE)</label>
			<div class="row">
				<input class="ui-input" type="text" id="devEmail" placeholder="s25001@gsm.hs.kr"/>
				<button class="ui-btn" type="button" onclick="devLogin()">로그인</button>
			</div>
			<% if(!googleReady) { %><p class="ui-hint">Google 로그인이 아직 설정되지 않았습니다. (web.xml의 GOOGLE_CLIENT_ID)</p><% } %>
		</div>
		<% } %>
	</div>
</main>

<jsp:include page="footer.jsp" />

<script>
	var ctx = '<%= ctx %>';
	var msg = document.getElementById('msg');

	function goHome(user) {
		if(user.mustChange) { location.href = ctx + '/account/password.jsp'; return; }
		location.href = ctx + (user.role === 'TEACHER' ? '/teacher/volunteerInbox.jsp' : '/student/home.jsp');
	}

	function pwLogin(e) {
		e.preventDefault();
		postLogin({email: document.getElementById('pwEmail').value.trim(), password: document.getElementById('pwPass').value}, '/api/v1/auth/login');
		return false;
	}

	function postLogin(body, path) {
		msg.textContent = '';
		fetch(ctx + (path || '/api/v1/auth/google'), {
			method: 'POST',
			headers: {'Content-Type': 'application/json'},
			body: JSON.stringify(body)
		}).then(function(r) {
			return r.json().then(function(j) { return {ok: r.ok, body: j}; });
		}).then(function(res) {
			if(res.ok) goHome(res.body.user);
			else msg.textContent = res.body.message || '로그인에 실패했습니다.';
		}).catch(function() {
			msg.textContent = '서버에 연결할 수 없습니다.';
		});
	}

	function onGoogle(response) {
		postLogin({idToken: response.credential});
	}

	function devLogin() {
		postLogin({email: document.getElementById('devEmail').value.trim()});
	}

	<% if(googleReady) { %>
	window.onload = function() {
		var wait = setInterval(function() {
			if(!window.google || !google.accounts) return;
			clearInterval(wait);
			google.accounts.id.initialize({client_id: '<%= esc(clientId) %>', callback: onGoogle});
			google.accounts.id.renderButton(document.getElementById('google-btn'),
				{theme: 'outline', size: 'large', text: 'signin_with', locale: 'ko'});
		}, 100);
	};
	<% } %>
</script>
</body>
</html>
