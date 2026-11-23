<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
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
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>로그인 - 봉사 활동 관리 서비스</title>
<% if(googleReady) { %>
<script src="https://accounts.google.com/gsi/client" async defer></script>
<% } %>
<style>
	.login-box { max-width: 360px; margin: 40px auto; padding: 28px; border: 1px solid #ddd; border-radius: 10px; text-align: center; }
	.login-box h2 { margin-top: 0; }
	#google-btn { display: flex; justify-content: center; margin: 20px 0 10px; }
	#msg { color: #c0392b; min-height: 20px; font-size: 14px; }
	.dev { margin-top: 24px; padding-top: 16px; border-top: 1px dashed #bbb; font-size: 13px; color: #666; }
	.dev input { width: 90%; padding: 6px; margin-bottom: 6px; }
</style>
</head>
<body>
<jsp:include page="header.jsp" />
<jsp:include page="nav.jsp" />

<section class="wrt-content">
	<div class="login-box">
		<h2>로그인</h2>
		<p>학교 구글 계정<%= domain != null && !domain.isBlank() ? "(@" + esc(domain) + ")" : "" %>으로 로그인하세요.</p>

		<% if(request.getParameter("error") != null) { %>
		<p style="color:#c0392b;"><%= esc(request.getParameter("error")) %></p>
		<% } %>
		<p><a href="<%= ctx %>/auth/datagsm" style="display:inline-block; padding:10px 24px; background:#000; color:#fff; text-decoration:none; border-radius:4px;">DataGSM으로 로그인</a></p>

		<% if(googleReady) { %>
		<div id="google-btn"></div>
		<% } else { %>
		<p style="color:#888;">Google 로그인이 아직 설정되지 않았습니다.<br/>(web.xml의 GOOGLE_CLIENT_ID)</p>
		<% } %>
		<div id="msg"></div>

		<% if(devMode) { %>
		<div class="dev">
			<p>개발용 로그인 (AUTH_DEV_MODE)</p>
			<input type="text" id="devEmail" placeholder="s25001@gsm.hs.kr"/>
			<button type="button" onclick="devLogin()">로그인</button>
		</div>
		<% } %>
	</div>
</section>

<jsp:include page="footer.jsp" />

<script>
	var ctx = '<%= ctx %>';
	var msg = document.getElementById('msg');

	function goHome(user) {
		location.href = ctx + (user.role === 'TEACHER' ? '/teacher/volunteerInbox.jsp' : '/student/home.jsp');
	}

	function postLogin(body) {
		msg.textContent = '';
		fetch(ctx + '/api/v1/auth/google', {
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
