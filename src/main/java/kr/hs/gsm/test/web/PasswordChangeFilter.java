package kr.hs.gsm.test.web;

import java.io.IOException;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import kr.hs.gsm.test.UserDTO;
import kr.hs.gsm.test.api.ApiServlet;

/**
 * 임시 비밀번호로 로그인한 사람은 비밀번호를 바꾸기 전까지 학생·교사 화면에 들어가지 못하고
 * 비밀번호 변경 화면(/account/password.jsp)으로 보낸다. (담당: 류수연)
 */
@WebFilter(urlPatterns = {"/student/*", "/teacher/*", "/export/*", "/volunteer/*", "/user/*"})
public class PasswordChangeFilter implements Filter {

	@Override
	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain) throws IOException, ServletException {
		HttpServletRequest req = (HttpServletRequest) request;
		HttpSession session = req.getSession(false);
		UserDTO user = session == null ? null : (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
		if(user != null && user.isMustChange()) {
			((HttpServletResponse) response).sendRedirect(req.getContextPath() + "/account/password.jsp");
			return;
		}
		chain.doFilter(request, response);
	}

}//class
