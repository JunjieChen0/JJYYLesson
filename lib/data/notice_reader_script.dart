import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// What the script of [buildNoticeReaderScript] made of a page.
const noticeReaderKinds = {'list', 'article'};

/// Lays out a page of the academic affairs office for a phone, with what the
/// page itself holds. Answers `list`, `article` or, having changed nothing,
/// `other`.
String buildNoticeReaderScript(ColorScheme scheme, AppLocalizations l10n) {
  String css(Color color) {
    int part(double value) => (value * 255).round();
    return 'rgba(${part(color.r)},${part(color.g)},${part(color.b)},'
        '${color.a.toStringAsFixed(2)})';
  }

  final settings = jsonEncode({
    'dark': scheme.brightness == Brightness.dark,
    'surface': css(scheme.surface),
    'card': css(scheme.surfaceContainerLow),
    'line': css(scheme.outlineVariant),
    'text': css(scheme.onSurface),
    'muted': css(scheme.onSurfaceVariant),
    'accent': css(scheme.primary),
    'chip': css(scheme.secondaryContainer),
    'onChip': css(scheme.onSecondaryContainer),
    'previous': l10n.noticesPrevious,
    'next': l10n.noticesNext,
    // The script fills in the numbers.
    'total': l10n.noticesTotal('#1', '#2', '#3'),
    'published': l10n.noticesPublished('#1'),
    'pdf': l10n.noticesPdf,
    'none': l10n.noticesNone,
  });
  return '($_script)($settings)';
}

const _script = r'''
function (o) {
  const page = document.documentElement;
  if (page.dataset.reader) return page.dataset.reader;
  const make = (tag, cls, text) => {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text) e.textContent = text;
    return e;
  };
  const clean = (e) => (e ? e.textContent : '').replace(/\s+/g, ' ').trim();
  const fill = (text, ...values) =>
    values.reduce((all, value, i) => all.replace('#' + (i + 1), value), text);
  const link = (a) =>
    a && !/^\s*javascript:/i.test(a.getAttribute('href') || 'javascript:')
      ? a.href : null;
  const root = make('main');

  const readList = (table) => {
    const paging = document.querySelector('.wp_paging');
    const part = (name) => clean(paging && paging.querySelector(name));
    const count = part('em.all_count');
    if (count) {
      root.append(make('p', 'info', fill(o.total, count,
        part('em.curr_page') || '1', part('em.all_pages') || '1')));
    }
    for (const row of table.querySelectorAll('tr')) {
      const a = row.querySelector('a[href]');
      const href = link(a);
      if (!href) continue;
      const card = make('a', 'card');
      card.href = href;
      card.append(make('b', '', (a.title || '').trim() || clean(a)));
      const date = clean(row.lastElementChild);
      if (/^\d{4}-\d{2}-\d{2}$/.test(date)) card.append(make('time', '', date));
      root.append(card);
    }
    if (!root.querySelector('.card')) root.append(make('p', 'none', o.none));
    const buttons = make('nav');
    for (const [name, label] of [['prev', o.previous], ['next', o.next]]) {
      const href = link(paging && paging.querySelector('a.' + name));
      if (!href) continue;
      const button = make('a', '', label);
      button.href = href;
      buttons.append(button);
    }
    root.append(buttons);
  };

  const readArticle = (content) => {
    const text = document.body.textContent;
    const card = make('article', 'card');
    card.append(make('h1', '', document.title.trim()));
    const date = /发布时间[：:]\s*(\d{4}-\d{2}-\d{2})/.exec(text);
    if (date) card.append(make('time', '', fill(o.published, date[1])));
    for (const player of content.querySelectorAll('[pdfsrc],iframe[src]')) {
      const file = player.getAttribute('pdfsrc') ||
        new URL(player.src, location.href).searchParams.get('file');
      if (!file) continue;
      const a = make('a', '', o.pdf);
      a.href = file;
      player.replaceWith(a);
    }
    content.querySelectorAll('script,style,object,embed')
      .forEach((e) => e.remove());
    for (const e of content.querySelectorAll('*')) {
      const align = e.style.textAlign || e.getAttribute('align');
      const isBold = parseInt(e.style.fontWeight) >= 600 ||
        e.style.fontWeight === 'bold';
      const isHidden = e.style.display === 'none';
      if (isHidden) { e.remove(); continue; }
      for (const name of ['style', 'class', 'width', 'height', 'align',
        'bgcolor', 'color', 'face', 'size', 'target', 'nowrap', 'download']) {
        e.removeAttribute(name);
      }
      if (align === 'center' || align === 'right') e.style.textAlign = align;
      if (isBold) e.style.fontWeight = '600';
    }
    for (const table of content.querySelectorAll('table')) {
      if (table.parentElement.closest('table')) continue;
      const box = make('div', 'scroll');
      table.replaceWith(box);
      box.append(table);
    }
    const body = make('div', 'content');
    body.append(...content.childNodes);
    card.append(body);
    root.append(card);
  };

  const table = document.querySelector('#newslist');
  const content = document.querySelector('.wp_articlecontent');
  if (!table && !content) return 'other';
  const kind = content ? 'article' : 'list';
  if (content) readArticle(content); else readList(table);

  document.querySelectorAll('link[rel~=stylesheet],style,meta[name=viewport]')
    .forEach((e) => e.remove());
  const viewport = make('meta');
  viewport.name = 'viewport';
  viewport.content = 'width=device-width,initial-scale=1';
  const style = make('style', '', `
    :root { color-scheme: ${o.dark ? 'dark' : 'light'}; }
    * { box-sizing: border-box; }
    html, body { margin: 0; padding: 0; background: ${o.surface}; }
    body { color: ${o.text}; font: 16px/1.7 sans-serif;
      overflow-wrap: anywhere; -webkit-text-size-adjust: 100%; }
    main { padding: 8px 16px 32px; }
    a { color: ${o.accent}; }
    .info { margin: 0 0 8px; text-align: right; }
    .none { margin: 48px 0; text-align: center; }
    .info, .none, time { color: ${o.muted}; font-size: 13px; }
    .card { display: block; margin: 0 0 12px; padding: 16px;
      background: ${o.card}; border: 1px solid ${o.line};
      border-radius: 18px; color: inherit; text-decoration: none; }
    .card b { display: block; font-weight: 600; line-height: 1.5; }
    time { display: block; margin-top: 6px; }
    nav { display: flex; gap: 12px; }
    nav a { flex: 1; padding: 10px; border-radius: 20px; text-align: center;
      text-decoration: none; background: ${o.chip}; color: ${o.onChip}; }
    h1 { margin: 0; font-size: 20px; line-height: 1.45; }
    .content { margin-top: 16px; }
    .content p { margin: 0 0 10px; }
    .content h1, .content h2, .content h3 { font-size: 17px; }
    .content img { max-width: 100%; height: auto; }
    .content iframe { width: 100%; height: 240px; border: 0; }
    .scroll { overflow-x: auto; margin: 0 0 12px; }
    table { border-collapse: collapse; font-size: 14px; line-height: 1.5; }
    td, th { min-width: 56px; padding: 6px 8px; border: 1px solid ${o.line};
      overflow-wrap: normal; }
    td p { margin: 0 !important; }`);
  document.head.append(viewport, style);
  for (const name of [...document.body.getAttributeNames()]) {
    document.body.removeAttribute(name);
  }
  document.body.replaceChildren(root);
  page.removeAttribute('style');
  page.removeAttribute('class');
  page.dataset.reader = kind;
  scrollTo(0, 0);
  return kind;
}''';
