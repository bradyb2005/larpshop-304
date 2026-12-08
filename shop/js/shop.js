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

  // ---------- site header height, for things that stick just below it (CSS var --header-h) ----------
  var siteHeader = $('.site-header');
  if (siteHeader) {
    var setHeaderH = function () { document.documentElement.style.setProperty('--header-h', siteHeader.offsetHeight + 'px'); };
    setHeaderH();
    window.addEventListener('resize', setHeaderH);
  }

  // ---------- sortable tables: <table data-sortable>; click a heading to sort, click again to reverse ----------
  // A cell's data-sort attribute (or an input's value) is used before its text. Rows with class "attached"
  // (e.g. an order's item details) move with the row above them. Headings with no text are not sortable.
  $all('table[data-sortable]').forEach(function (table) {
    var tbody = table.tBodies[0];
    var headRow = table.tHead && table.tHead.rows[table.tHead.rows.length - 1];
    if (!tbody || !headRow) return;
    var colOf = [], c = 0;   // heading index -> cell index (headings can span columns)
    Array.prototype.forEach.call(headRow.cells, function (th, i) { colOf[i] = c; c += th.colSpan || 1; });
    var valueOf = function (row, col) {
      var cell = row.cells[col];
      if (!cell) return '';
      if (cell.hasAttribute('data-sort')) return cell.getAttribute('data-sort');
      var input = cell.querySelector('input:not([type=hidden]), select');
      return (input ? input.value : cell.textContent).trim();
    };
    var asNumber = function (v) {
      var t = String(v).replace(/[$,%#\s]/g, '');
      return /^-?\d+(\.\d+)?$/.test(t) ? parseFloat(t) : null;
    };
    Array.prototype.forEach.call(headRow.cells, function (th, i) {
      if (!th.textContent.trim() || th.hasAttribute('data-nosort')) return;
      th.classList.add('sortable');
      th.tabIndex = 0;
      th.setAttribute('aria-sort', 'none');
      var sort = function () {
        var dir = th.getAttribute('aria-sort') === 'ascending' ? 'descending' : 'ascending';
        Array.prototype.forEach.call(headRow.cells, function (h) { if (h.classList.contains('sortable')) h.setAttribute('aria-sort', 'none'); });
        th.setAttribute('aria-sort', dir);
        var col = colOf[i], groups = [], rest = [];
        Array.prototype.forEach.call(tbody.rows, function (row) {
          if (row.classList.contains('attached') && groups.length) groups[groups.length - 1].rows.push(row);
          else if (row.cells.length === 1 && row.cells[0].colSpan > 1) rest.push(row);   // "nothing found" style rows
          else groups.push({ rows: [row], key: valueOf(row, col) });
        });
        var sign = dir === 'ascending' ? 1 : -1;
        groups.sort(function (a, b) {
          var na = asNumber(a.key), nb = asNumber(b.key);
          if (na !== null && nb !== null) return (na - nb) * sign;
          return a.key.localeCompare(b.key, undefined, { numeric: true, sensitivity: 'base' }) * sign;
        });
        groups.forEach(function (g) { g.rows.forEach(function (r) { tbody.appendChild(r); }); });
        rest.forEach(function (r) { tbody.appendChild(r); });
      };
      th.addEventListener('click', function (e) { if (e.target.closest('a')) return; sort(); if (e.detail) th.blur(); });   // links in headings just navigate   // no focus ring after a mouse click
      th.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); sort(); } });
      if (th.hasAttribute('data-default-sort')) sort();   // th[data-default-sort]: table starts sorted ascending by this column
    });
  });

  // ---------- show/hide a table row from a button: <button data-toggle-row="rowId"> ----------
  document.addEventListener('click', function (e) {
    var btn = e.target.closest && e.target.closest('[data-toggle-row]');
    if (!btn) return;
    var row = document.getElementById(btn.getAttribute('data-toggle-row'));
    if (!row) return;
    row.hidden = !row.hidden;
    btn.setAttribute('aria-expanded', String(!row.hidden));
  });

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

  // ---------- searchable dropdowns: <select data-searchable> becomes a type-to-search box ----------
  // The <select> stays in the form (hidden) and holds the chosen value; without JS it is a normal dropdown.
  $all('select[data-searchable]').forEach(function (select) {
    var items = [];   // { value, text, group }
    $all('option', select).forEach(function (o) {
      items.push({ value: o.value, text: o.textContent, group: o.parentNode.tagName === 'OPTGROUP' ? o.parentNode.label : '' });
    });
    var emptyItem = items.filter(function (it) { return it.value === ''; })[0];   // e.g. "All products"
    var choices = items.filter(function (it) { return it.value !== ''; });
    var mustChoose = select.required;
    select.required = false;   // a hidden control can't show the browser's "required" bubble; the text box does it

    var wrap = document.createElement('div');
    wrap.className = 'combo';
    var input = document.createElement('input');
    input.type = 'text';
    input.autocomplete = 'off';
    input.placeholder = select.getAttribute('data-searchable') || 'Type to search';
    input.setAttribute('role', 'combobox');
    input.setAttribute('aria-expanded', 'false');
    if (select.id) { input.id = select.id; select.removeAttribute('id'); }   // keeps the <label for> working
    var list = document.createElement('div');
    list.className = 'combo-list';
    list.setAttribute('role', 'listbox');
    list.hidden = true;
    select.parentNode.insertBefore(wrap, select);
    wrap.appendChild(input);
    wrap.appendChild(list);
    wrap.appendChild(select);
    select.hidden = true;

    if (mustChoose) select.selectedIndex = -1;   // start empty instead of silently picking the first product
    var chosen = function () { return items.filter(function (it) { return it.value === select.value && select.selectedIndex >= 0; })[0]; };
    var showChosen = function () { var c = chosen(); input.value = c && c.value !== '' ? c.text : ''; };
    var validate = function () { input.setCustomValidity(mustChoose && !select.value ? 'Choose a product from the list.' : ''); };
    showChosen();
    validate();

    var active = -1, shown = [];
    var close = function () { list.hidden = true; input.setAttribute('aria-expanded', 'false'); active = -1; };
    var mark = function (i) {
      $all('.combo-option', list).forEach(function (el, j) { el.classList.toggle('active', j === i); });
      active = i;
      var el = $all('.combo-option', list)[i];
      if (el) el.scrollIntoView({ block: 'nearest' });
    };
    var pick = function (it) {
      if (it) { select.value = it.value; } else if (emptyItem) { select.value = ''; } else { select.selectedIndex = -1; }
      showChosen();
      validate();
      close();
      select.dispatchEvent(new Event('change', { bubbles: true }));
    };
    var render = function (showAll) {
      var q = showAll ? '' : input.value.trim().toLowerCase();
      shown = choices.filter(function (it) { return !q || (it.text + ' ' + it.group).toLowerCase().indexOf(q) >= 0; });
      list.innerHTML = '';
      if (!shown.length) {
        list.innerHTML = '<div class="combo-empty">No products match</div>';
      }
      var group = null;
      shown.forEach(function (it, i) {
        if (it.group !== group) {
          group = it.group;
          if (group) { var h = document.createElement('div'); h.className = 'combo-group'; h.textContent = group; list.appendChild(h); }
        }
        var el = document.createElement('div');
        el.className = 'combo-option';
        el.setAttribute('role', 'option');
        el.textContent = it.text;
        el.addEventListener('mousedown', function (e) { e.preventDefault(); pick(it); });
        list.appendChild(el);
      });
      list.hidden = false;
      input.setAttribute('aria-expanded', 'true');
      mark(q && shown.length ? 0 : -1);
    };

    input.addEventListener('input', function () {
      if (!input.value.trim()) pick(null); else { select.selectedIndex = emptyItem ? 0 : -1; if (emptyItem) select.value = ''; validate(); }
      render();
    });
    input.addEventListener('focus', function () { input.select(); render(true); });   // full list until you type
    input.addEventListener('keydown', function (e) {
      if (list.hidden && (e.key === 'ArrowDown' || e.key === 'ArrowUp')) { render(true); e.preventDefault(); return; }
      if (e.key === 'ArrowDown') { mark(Math.min(active + 1, shown.length - 1)); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { mark(Math.max(active - 1, 0)); e.preventDefault(); }
      else if (e.key === 'Enter' && !list.hidden) { if (active >= 0) { pick(shown[active]); e.preventDefault(); } }
      else if (e.key === 'Escape') { showChosen(); close(); }
    });
    input.addEventListener('blur', function () {
      // Leaving the box: keep a real choice (or none), never half-typed text.
      if (!list.hidden && shown.length === 1 && input.value.trim()) pick(shown[0]); else { showChosen(); close(); }
    });
  });

  // ---------- icon dropdowns: <select data-icon-select>, each <option data-icon="<svg>"> ----------
  // A button shows the chosen option with its icon; the hidden <select> keeps the value. Without JS it is a normal dropdown.
  $all('select[data-icon-select]').forEach(function (select) {
    var wrap = document.createElement('div');
    wrap.className = 'combo icon-select';
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'icon-select-btn';
    btn.setAttribute('aria-haspopup', 'listbox');
    btn.setAttribute('aria-expanded', 'false');
    if (select.id) { btn.id = select.id; select.removeAttribute('id'); }   // keeps the <label for> working
    var list = document.createElement('div');
    list.className = 'combo-list';
    list.setAttribute('role', 'listbox');
    list.hidden = true;
    select.parentNode.insertBefore(wrap, select);
    wrap.appendChild(btn);
    wrap.appendChild(list);
    wrap.appendChild(select);
    select.hidden = true;

    var label = function (o) {
      var icon = o.getAttribute('data-icon');
      return (icon ? '<span class="row-icon">' + icon + '</span>' : '') + '<span></span>';
    };
    var fill = function (el, o) { el.innerHTML = label(o); el.lastChild.textContent = o.textContent; };
    var opts = $all('option', select), active = -1;
    var els = opts.map(function (o, i) {
      var el = document.createElement('div');
      el.className = 'combo-option';
      el.setAttribute('role', 'option');
      fill(el, o);
      el.addEventListener('mousedown', function (e) { e.preventDefault(); pick(i); });
      list.appendChild(el);
      return el;
    });
    var show = function () {
      var o = opts[select.selectedIndex];
      if (o) fill(btn, o); else btn.textContent = 'Choose…';
      els.forEach(function (el, i) { el.setAttribute('aria-selected', i === select.selectedIndex ? 'true' : 'false'); });
    };
    var mark = function (i) { active = i; els.forEach(function (el, j) { el.classList.toggle('active', j === i); }); if (els[i]) els[i].scrollIntoView({ block: 'nearest' }); };
    var open = function () { list.hidden = false; btn.setAttribute('aria-expanded', 'true'); mark(Math.max(select.selectedIndex, 0)); };
    var close = function () { list.hidden = true; btn.setAttribute('aria-expanded', 'false'); };
    var pick = function (i) {
      select.selectedIndex = i;
      show();
      close();
      btn.focus();
      select.dispatchEvent(new Event('change', { bubbles: true }));
    };
    show();
    btn.addEventListener('click', function () { if (list.hidden) open(); else close(); });
    btn.addEventListener('blur', close);
    btn.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        if (list.hidden) { open(); return; }
        mark(e.key === 'ArrowDown' ? Math.min(active + 1, els.length - 1) : Math.max(active - 1, 0));
      }
      else if ((e.key === 'Enter' || e.key === ' ') && !list.hidden) { e.preventDefault(); if (active >= 0) pick(active); }
      else if (e.key === 'Escape') close();
    });
  });

  // ---------- review form: live character counter ----------
  $all('textarea[data-counter]').forEach(function (ta) {
    var out = document.getElementById(ta.getAttribute('data-counter'));
    var max = parseInt(ta.getAttribute('maxlength'), 10);
    var update = function () { out.textContent = ta.value.length + ' / ' + max; };
    ta.addEventListener('input', update);
    update();
  });
})();
