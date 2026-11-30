<%@ tag pageEncoding="UTF-8" body-content="empty" description="마스코트 체키 (size: 가로 px, 기본 72)" %>
<%@ attribute name="size" description="가로 크기(px), 기본 72" %>
<%
	String size = (String) jspContext.getAttribute("size");
	if(size == null || !size.matches("\\d{2,3}")) size = "72";
%>
<span class="ui-mascot" style="width: <%= size %>px" aria-hidden="true"><svg viewBox="0 0 120 120"><ellipse class="mc-shadow" cx="60" cy="114" rx="30" ry="4.5"/><g class="mc-body-g"><path class="mc-body" d="M60 24c-26 0-42 18-42 42s16 42 42 42 42-18 42-42-16-42-42-42z"/><path class="mc-check" d="M45 20l10 10 20-23"/><ellipse class="mc-eye" cx="46" cy="68" rx="4.5" ry="6"/><ellipse class="mc-eye" cx="74" cy="68" rx="4.5" ry="6"/><circle class="mc-cheek" cx="36" cy="80" r="7"/><circle class="mc-cheek" cx="84" cy="80" r="7"/><path class="mc-mouth" d="M53 80q7 8 14 0"/><circle class="mc-hand" cx="19" cy="84" r="7"/><circle class="mc-hand" cx="101" cy="84" r="7"/></g></svg></span>
