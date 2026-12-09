<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// Credits for the two group members. Linked only from the footer.
// A photo is shown if img/team/<file> exists; otherwise the person's initials.
// name, email, photo, initials, bio ("" for none yet), GitHub URL, LinkedIn URL, Instagram URL ("" to hide), optional italic quote
String[][] team = {
    { "Brady Bracken", "bradyryanbracken@gmail.com", "img/team/brady.jpg", "BB",
      "Brady Bracken, co-founder of LarpShop, is a third-year Computer Science student at UBC Okanagan. "
    + "He larps as a professional singer while running the SUO Karaoke Club, and larps as a programmer too.",
      "https://github.com/bradyb2005/", "https://www.linkedin.com/in/bradyryanbracken/", "https://www.instagram.com/bradster_boi/",
      "Bro really vibe-coded most of this site? \uD83D\uDE02\uD83D\uDE02" },
    { "Harrison Kayihura", "harrisonkayihura@gmail.com", "img/team/harrison.jpg", "HK",
      "Harrison Kayihura, co-founder of LarpShop, is a Computer Science major at UBC Okanagan. "
    + "A professional video game and anime larper, Harrison is also president of the SUO Chess Club.",
      "https://github.com/HKUBC", "", "", "I larp everything." },
};
// AI tools we used: icon, name, made by, what it did here
String[][] tools = {
    { "\uD83C\uDF4C", "Nano Banana", "Google Gemini",
      "Shot every product photo in the shop. No studio, no photographer, and no actual products required." },
    { "\u2733", "Claude", "Anthropic",
      "Wrote a lot of the code behind this site. See Brady's bio." },
    { "\uD83D\uDC33", "Docker AI", "Docker",
      "We used it to fix one container error during setup by accident. Didn't do much else, but hey, we thought it deserved a mention." },
    { "⌨️", "VS Code Autofill", "Microsoft",
      "Who doesn't use this feature? If you say you don't, you're lying." },
};
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Credits</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Credits</h1>
<p class="muted team-intro">LarpShop was built by COSC 304 Group 63.</p>
<div class="team-row">
<div class="team">
  <% for (String[] m : team) { String photo = existingImage(m[2]); %>
  <article class="team-card panel">
    <% if (!m[5].isEmpty() || !m[6].isEmpty() || !m[7].isEmpty()) { %>
    <div class="team-links">
      <% if (!m[5].isEmpty()) { %>
      <a class="social-btn" href="<%= escapeHtml(m[5]) %>" target="_blank" rel="noopener" aria-label="<%= escapeHtml(m[0]) %> on GitHub" title="GitHub">
        <svg viewBox="0 0 16 16" aria-hidden="true"><path fill="currentColor" d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z"/></svg></a>
      <% } %>
      <% if (!m[6].isEmpty()) { %>
      <a class="social-btn" href="<%= escapeHtml(m[6]) %>" target="_blank" rel="noopener" aria-label="<%= escapeHtml(m[0]) %> on LinkedIn" title="LinkedIn">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M20.45 20.45h-3.56v-5.57c0-1.33-.02-3.04-1.85-3.04-1.85 0-2.14 1.45-2.14 2.94v5.67H9.35V9h3.41v1.56h.05c.48-.9 1.64-1.85 3.37-1.85 3.6 0 4.27 2.37 4.27 5.46v6.28zM5.34 7.43a2.06 2.06 0 1 1 0-4.13 2.06 2.06 0 0 1 0 4.13zM7.12 20.45H3.56V9h3.56v11.45zM22.22 0H1.77C.79 0 0 .77 0 1.73v20.54C0 23.23.79 24 1.77 24h20.45c.98 0 1.78-.77 1.78-1.73V1.73C24 .77 23.2 0 22.22 0z"/></svg></a>
      <% } %>
      <% if (!m[7].isEmpty()) { %>
      <a class="social-btn" href="<%= escapeHtml(m[7]) %>" target="_blank" rel="noopener" aria-label="<%= escapeHtml(m[0]) %> on Instagram" title="Instagram">
        <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg></a>
      <% } %>
    </div>
    <% } %>
    <% if (photo != null) { %>
      <img class="team-photo" src="<%= escapeHtml(photo) %>" alt="<%= escapeHtml(m[0]) %>">
    <% } else { %>
      <div class="team-photo team-initials" aria-hidden="true"><%= m[3] %></div>
    <% } %>
    <div class="team-info">
      <h2><%= escapeHtml(m[0]) %></h2>
      <a class="team-email" href="mailto:<%= m[1] %>"><%= escapeHtml(m[1]) %></a>
      <% if (!m[4].isEmpty()) { %><p class="team-bio"><%= escapeHtml(m[4]) %><% if (m.length > 8) { %>&#32;<em>&ldquo;<%= escapeHtml(m[8]) %>&rdquo;</em><% } %></p><% } else { %><p class="team-bio muted">Bio coming soon.</p><% } %>
    </div>
  </article>
  <% } %>
</div>
<img class="team-meme" src="img/team/no-limit-to-the-larp.png" alt="There's no limit to the larp.">
</div>
<h2 class="tools-head">Goated AI Tools We Used</h2>
<div class="tools">
  <% for (String[] t : tools) { %>
  <article class="tool-card panel">
    <div class="tool-icon" aria-hidden="true"><%= t[0] %></div>
    <div>
      <h3><%= escapeHtml(t[1]) %> <small class="muted">by <%= escapeHtml(t[2]) %></small></h3>
      <p><%= escapeHtml(t[3]) %></p>
    </div>
  </article>
  <% } %>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
