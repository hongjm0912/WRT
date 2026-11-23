<%@ tag pageEncoding="UTF-8" body-content="empty" description="페이지 제목 (경로, 제목, 설명) - .ui-page-header 안 왼쪽에 둠" %>
<%@ tag import="kr.hs.gsm.test.web.Html" %>
<%@ attribute name="section" required="true" %>
<%@ attribute name="title" required="true" %>
<%@ attribute name="description" %>
<div>
	<div class="ui-breadcrumb"><span><%= Html.esc(jspContext.getAttribute("section")) %></span><span><%= Html.esc(jspContext.getAttribute("title")) %></span></div>
	<h1><%= Html.esc(jspContext.getAttribute("title")) %></h1>
	<% if(jspContext.getAttribute("description") != null) { %><p><%= Html.esc(jspContext.getAttribute("description")) %></p><% } %>
</div>
