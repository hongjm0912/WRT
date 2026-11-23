<%@ tag pageEncoding="UTF-8" body-content="empty" description="상태 배지" %>
<%@ tag import="kr.hs.gsm.test.web.Html" %>
<%@ attribute name="text" required="true" %>
<%@ attribute name="tone" description="success / warning / danger / brand (없으면 회색)" %>
<span class="ui-badge ${tone}"><%= Html.esc(jspContext.getAttribute("text")) %></span>
