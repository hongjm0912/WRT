<%@ tag pageEncoding="UTF-8" body-content="scriptless" description="빈 화면 (아이콘, 제목, 설명) + 본문은 버튼" %>
<%@ tag import="kr.hs.gsm.test.web.Html" %>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ attribute name="icon" required="true" %>
<%@ attribute name="title" required="true" %>
<%@ attribute name="description" %>
<div class="ui-empty">
	<div class="ui-empty-icon"><ui:icon name="${icon}"/></div>
	<h3><%= Html.esc(jspContext.getAttribute("title")) %></h3>
	<% if(jspContext.getAttribute("description") != null) { %><p><%= Html.esc(jspContext.getAttribute("description")) %></p><% } %>
	<jsp:doBody/>
</div>
