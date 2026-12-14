<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8" isErrorPage="true"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="kr.hs.gsm.test.DataAccessException" %>
<%
	//공통 오류 화면 - web.xml 의 error-page 로 연결. 내부 오류 내용(스택 트레이스)은 화면에 내보내지 않는다. - 담당: 류수연
	Integer code = (Integer) request.getAttribute("jakarta.servlet.error.status_code");
	Throwable cause = (Throwable) request.getAttribute("jakarta.servlet.error.exception");
	int status = code == null ? 500 : code;

	String title = "오류가 발생했습니다";
	String message = "요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요.";
	if(DataAccessException.causedBy(cause)) {
		status = 503;
		response.setStatus(503);
		title = "데이터베이스 연결 오류";
		message = "데이터베이스에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요.";
	} else if(status == 404) {
		title = "페이지를 찾을 수 없습니다";
		message = "주소가 잘못되었거나 변경되었습니다.";
	} else if(status == 403) {
		title = "접근할 수 없습니다";
		message = "이 화면을 볼 권한이 없습니다.";
	}
	String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><%= title %> - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
</head>
<body>
<main class="ui login">
	<div class="ui-card">
		<div class="login-mascot"><ui:mascot size="96"/></div>
		<div class="login-logo"><span class="login-name"><%= title %></span></div>
		<p class="lead"><%= message %> (<%= status %>)</p>
		<a class="ui-btn ui-btn-primary ui-btn-block" href="<%= ctx %>/index.jsp">홈으로 가기</a>
	</div>
</main>
</body>
</html>
