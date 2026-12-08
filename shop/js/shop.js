// LarpShop client-side interactivity (AJAX). Every feature also works without
// JavaScript: forms post normally and the server redirects.
(function () {
  'use strict';

  function $(sel, root) { return (root || document).querySelector(sel); }
  function $all(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }

  function money(n) {
    return new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD' }).format(n);
  }

  var toastTimer;
  function toast(html) {
    var t = $('#toast');
    if (!t) return;
    t.innerHTML = html;
    t.classList.add('show');
    t.style.pointerEvents = 'auto';
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { t.classList.remove('show'); t.style.pointerEvents = 'none'; }, 3200);
  }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function setCartCount(count) {
    var b = $('#cart-count');
    if (!b) return;
    b.textContent = count;
    b.classList.remove('bump');
    void b.offsetWidth; // restart the animation
    b.classList.add('bump');
  }

  function postForm(url, data) {
    var body = new URLSearchParams(data);
    body.set('ajax', '1');
    return fetch(url, {
      method: 'POST',
      headers: { 'Accept': 'application/json' },
      body: body,
      credentials: 'same-origin'
    }).then(function (r) {
      if (!r.ok && r.headers.get('content-type') && r.headers.get('content-type').indexOf('json') < 0)
        throw new Error('HTTP ' + r.status);
      return r.json();
    });
  }

  // ---------- confirm dialogs on destructive forms and links (e.g. Log Out) ----------
  document.addEventListener('submit', function (e) {
    var form = e.target;
    if (form.hasAttribute('data-confirm') && !window.confirm(form.getAttribute('data-confirm'))) {
      e.preventDefault();
      e.stopImmediatePropagation();
    }
  }, true);
  document.addEventListener('click', function (e) {
    var link = e.target.closest && e.target.closest('a[data-confirm]');
    if (link && !window.confirm(link.getAttribute('data-confirm'))) e.preventDefault();
  });

  // ---------- add to cart without leaving the page ----------
  document.addEventListener('submit', function (e) {
    var form = e.target;
    if (!form.classList.contains('add-form')) return;
    e.preventDefault();
    var btn = $('button', form);
    if (btn) btn.disabled = true;
    postForm(form.action, new FormData(form))
      .then(function (res) {
        if (!res.ok) { toast(escapeHtml(res.message || 'Could not add to cart.')); return; }
        setCartCount(res.count);
        toast('Added <strong>' + escapeHtml(res.name) + '</strong><a href="cart/showcart.jsp">View cart &rarr;</a>');
      })
      .catch(function () { form.submit(); })
      .then(function () { if (btn) btn.disabled = false; });
  });

  // ---------- cart page: live quantity changes and removal ----------
  var cartTable = $('#cart-table');
  if (cartTable) {
    var updateCart = function (row, qty) {
      var id = row.getAttribute('data-id');
      if (qty <= 0) row.classList.add('removing');
      return postForm('cart/updatecart.jsp', { id: id, qty: String(qty) }).then(function (res) {
        row.classList.remove('removing');
        if (!res.ok) { toast(escapeHtml(res.message || 'Could not update cart.')); return; }
        setCartCount(res.count);
        if (res.count === 0) { window.location.reload(); return; }
        if (res.removed) {
          row.parentNode.removeChild(row);
          toast('Item removed from your cart.');
        } else {
          $('.qty-input', row).value = res.qty;
          $('[data-line-total]', row).textContent = money(res.lineTotal);
        }
        $all('[data-cart-total]').forEach(function (el) { el.textContent = money(res.total); });
      }).catch(function () { window.location.reload(); });
    };

    cartTable.addEventListener('change', function (e) {
      if (!e.target.classList.contains('qty-input')) return;
      var qty = parseInt(e.target.value, 10);
      if (isNaN(qty) || qty < 0) qty = 1;
      if (qty > 99) qty = 99;
      updateCart(e.target.closest('tr'), qty);
    });
    cartTable.addEventListener('submit', function (e) {
      var form = e.target;
      if (form.classList.contains('remove-form')) {
        e.preventDefault();
        updateCart(form.closest('tr'), 0);
      } else if (form.classList.contains('qty-form')) {
        e.preventDefault();
        var input = $('.qty-input', form);
        updateCart(form.closest('tr'), parseInt(input.value, 10) || 0);
      }
    });
    $all('.qty-form .qty-submit', cartTable).forEach(function (b) { b.style.display = 'none'; });
  }

  // ---------- header search suggestions ----------
  var q = $('#header-q');
  var box = $('#suggest-box');
  if (q && box) {
    var timer, active = -1, lastQuery = '';
    var hide = function () { box.hidden = true; active = -1; };
    var highlight = function () {
      $all('a', box).forEach(function (a, i) { a.classList.toggle('active', i === active); });
    };
    q.addEventListener('input', function () {
      clearTimeout(timer);
      var term = q.value.trim();
      if (term.length < 2) { hide(); return; }
      timer = setTimeout(function () {
        lastQuery = term;
        fetch('products/suggest.jsp?q=' + encodeURIComponent(term), { credentials: 'same-origin' })
          .then(function (r) { return r.json(); })
          .then(function (items) {
            if (term !== lastQuery) return;
            if (!items.length) {
              box.innerHTML = '<a href="products/listprod.jsp?q=' + encodeURIComponent(term) + '">No quick matches &mdash; search all</a>';
            } else {
              box.innerHTML = items.map(function (it) {
                return '<a role="option" href="products/product.jsp?id=' + it.id + '"><span>' + escapeHtml(it.name) +
                  '</span><span class="s-price">' + money(it.price) + '</span></a>';
              }).join('');
            }
            box.hidden = false;
            active = -1;
          }).catch(hide);
      }, 180);
    });
    q.addEventListener('keydown', function (e) {
      var links = $all('a', box);
      if (box.hidden || !links.length) return;
      if (e.key === 'ArrowDown') { active = Math.min(active + 1, links.length - 1); highlight(); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { active = Math.max(active - 1, -1); highlight(); e.preventDefault(); }
      else if (e.key === 'Enter' && active >= 0) { window.location = links[active].href; e.preventDefault(); }
      else if (e.key === 'Escape') { hide(); }
    });
    document.addEventListener('click', function (e) { if (!e.target.closest('.header-search')) hide(); });
  }

  // ---------- shop page: filter and sort without reloading ----------
  var filterForm = $('#filter-form');
  var results = $('#results');
  if (filterForm && results) {
    var ftimer;
    var refresh = function () {
      var params = new URLSearchParams(new FormData(filterForm));
      var sort = $('#sort');
      if (sort) params.set('sort', sort.value);
      Array.from(params.keys()).forEach(function (k) { if (!params.get(k)) params.delete(k); });
      var qs = params.toString();
      history.replaceState(null, '', 'products/listprod.jsp' + (qs ? '?' + qs : ''));
      params.set('partial', '1');
      results.classList.add('loading');
      fetch('products/listprod.jsp?' + params.toString(), { credentials: 'same-origin' })
        .then(function (r) { return r.text(); })
        .then(function (html) {
          // The response starts with the page banner (it changes with the category), then the results.
          var tpl = document.createElement('template');
          tpl.innerHTML = html;
          var newBanner = tpl.content.querySelector('.page-banner');
          var oldBanner = $('.page-banner');
          if (newBanner) {
            if (oldBanner) oldBanner.replaceWith(newBanner); else newBanner.remove();
          }
          results.innerHTML = '';
          results.appendChild(tpl.content);
        })
        .catch(function () { filterForm.submit(); })
        .then(function () { results.classList.remove('loading'); });
    };
    filterForm.addEventListener('input', function (e) {
      clearTimeout(ftimer);
      ftimer = setTimeout(refresh, /^(text|search|number|range)$/.test(e.target.type) ? 300 : 0);
    });
    filterForm.addEventListener('change', function () { clearTimeout(ftimer); refresh(); });
    filterForm.addEventListener('submit', function (e) { e.preventDefault(); refresh(); });
    document.addEventListener('change', function (e) { if (e.target.id === 'sort') refresh(); });
    var applyBtn = $('.apply-btn', filterForm);
    if (applyBtn) applyBtn.style.display = 'none';
    var range = $('#minBelieve');
    var rangeOut = $('#minBelieveOut');
    if (range && rangeOut) range.addEventListener('input', function () { rangeOut.textContent = range.value + '%'; });
  }

  // ---------- review form: live character counter ----------
  $all('textarea[data-counter]').forEach(function (ta) {
    var out = document.getElementById(ta.getAttribute('data-counter'));
    var max = parseInt(ta.getAttribute('maxlength'), 10);
    var update = function () { out.textContent = ta.value.length + ' / ' + max; };
    ta.addEventListener('input', update);
    update();
  });
})();
