<%@ tag pageEncoding="UTF-8" body-content="empty" description="통계 카드 (이름, 값, 보조 설명, 아이콘)" %>
<%@ tag import="kr.hs.gsm.test.web.Html" %>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ attribute name="label" required="true" %>
<%@ attribute name="value" required="true" %>
<%@ attribute name="hint" %>
<%@ attribute name="icon" required="true" %>
<%@ attribute name="tone" description="brand / success / danger (없으면 회색)" %>
<div class="ui-card ui-stat">
	<div class="ui-stat-top">
		<span class="ui-stat-label"><%= Html.esc(jspContext.getAttribute("label")) %></span>
		<span class="ui-stat-icon ${tone}"><ui:icon name="${icon}"/></span>
	</div>
	<div class="ui-stat-value"><%= Html.esc(jspContext.getAttribute("value")) %></div>
	<% if(jspContext.getAttribute("hint") != null) { %><div class="ui-stat-hint"><%= Html.esc(jspContext.getAttribute("hint")) %></div><% } %>
</div>
