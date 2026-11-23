<%@ tag pageEncoding="UTF-8" body-content="empty" description="아바타 + 이름 + 보조 줄" %>
<%@ tag import="kr.hs.gsm.test.web.Html" %>
<%@ attribute name="name" required="true" %>
<%@ attribute name="sub" %>
<%@ attribute name="tone" description="success / danger (없으면 파랑)" %>
<%@ attribute name="size" description="lg 면 큰 아바타" %>
<% String name = (String) jspContext.getAttribute("name"); %>
<div class="ui-person">
	<span class="ui-avatar ${tone} ${size}" aria-hidden="true"><%= Html.esc(Html.initial(name)) %></span>
	<div><b><%= Html.esc(name) %></b><% if(jspContext.getAttribute("sub") != null) { %><small><%= Html.esc(jspContext.getAttribute("sub")) %></small><% } %></div>
</div>
