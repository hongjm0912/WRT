<%@ tag pageEncoding="UTF-8" body-content="empty" description="진행 막대 (0~100%, 넘으면 꽉 참)" %>
<%@ attribute name="percent" required="true" type="java.lang.Double" %>
<%@ attribute name="tone" description="success / danger (없으면 파랑)" %>
<%@ attribute name="label" description="오른쪽 글자 (없으면 %)" %>
<%
	double p = (Double) jspContext.getAttribute("percent");
	String label = (String) jspContext.getAttribute("label");
%>
<div class="ui-progress" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="<%= Math.min(p, 100) %>">
	<span class="ui-progress-track"><span class="ui-progress-fill ${tone}" style="width: <%= Math.min(p, 100) %>%"></span></span>
	<span class="ui-progress-label"><%= label != null ? kr.hs.gsm.test.web.Html.esc(label) : p + "%" %></span>
</div>
