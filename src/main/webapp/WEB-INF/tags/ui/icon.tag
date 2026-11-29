<%@ tag pageEncoding="UTF-8" body-content="empty" description="아이콘 (선 아이콘, 24x24)" %>
<%@ attribute name="name" required="true" %>
<%
	String n = (String) jspContext.getAttribute("name");
	String d;
	switch(n) {
		case "download": d = "M12 4v11m0 0-4-4m4 4 4-4M4 19h16"; break;
		case "upload":   d = "M12 16V5m0 0-4 4m4-4 4 4M4 19h16"; break;
		case "search":   d = "m20 20-4.5-4.5M11 18a7 7 0 1 1 0-14 7 7 0 0 1 0 14Z"; break;
		case "users":    d = "M16 20v-1.5A3.5 3.5 0 0 0 12.5 15h-5A3.5 3.5 0 0 0 4 18.5V20M10 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7Zm10 9v-1.5a3.5 3.5 0 0 0-2.5-3.35M15 4.15a3.5 3.5 0 0 1 0 6.7"; break;
		case "clock":    d = "M12 7v5l3 2M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z"; break;
		case "check":    d = "M9 12l2 2 4-4M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z"; break;
		case "alert":    d = "M12 8v4m0 4h.01M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z"; break;
		case "x":        d = "M18 6 6 18M6 6l12 12"; break;
		case "chevron":  d = "m9 18 6-6-6-6"; break;
		case "sort":     d = "m8 9 4-4 4 4M16 15l-4 4-4-4"; break;
		case "up":       d = "m6 15 6-6 6 6"; break;
		case "down":     d = "m6 9 6 6 6-6"; break;
		case "file":     d = "M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8l-5-5Zm0 0v5h5M9 13h6M9 17h4"; break;
		case "inbox":    d = "M22 12h-6l-2 3h-4l-2-3H2m20 0v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6m20 0-3.5-7h-13L2 12"; break;
		case "plus":     d = "M12 5v14M5 12h14"; break;
		default:         d = "";
	}
%><svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="<%= d %>"/></svg>
