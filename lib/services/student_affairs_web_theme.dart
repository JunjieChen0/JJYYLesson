import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Gives the school's mobile pages the app's colours and shapes.
///
/// Only styles change; the pages' forms and rules stay the school's. The
/// pages are written for a light background, so [scheme] must be light.
String buildStudentAffairsTheme(ColorScheme scheme) {
  String hex(Color color) =>
      '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';

  final primary = hex(scheme.primary);
  final onPrimary = hex(scheme.onPrimary);
  final page = hex(scheme.surface);
  final tint = hex(
    Color.alphaBlend(
      scheme.primaryContainer.withValues(alpha: 0.35),
      scheme.surface,
    ),
  );
  // Colours the site hard-codes, as browsers report them.
  final colors = {
    for (final rgb in _accentColors) 'rgb($rgb)': primary,
    for (final rgb in _tintColors) 'rgb($rgb)': tint,
    for (final rgb in _pageColors) 'rgb($rgb)': page,
  };
  final css = '''
:root{--van-primary-color:$primary;--van-blue:$primary;
--van-background-color:$page;--van-background-color-light:$page;
--van-border-radius-md:12px}
html,body,#app{background:$page!important}
.van-nav-bar:not(:has(.van-nav-bar__right)){display:none!important}
.app-container:not(:has(.van-nav-bar__right)){padding-top:0!important}
.tool-box{display:none!important}
.van-cell-group--inset{border-radius:18px!important}
.van-button--primary{background:$primary!important;
border-color:$primary!important;color:$onPrimary!important}
.van-popup--bottom{border-radius:24px 24px 0 0}
.van-dialog{border-radius:24px!important}
''';
  return '''
(() => {
  const colors = ${jsonEncode(colors)};
  const css = ${jsonEncode(css)};
  const recolor = (rules) => {
    for (const rule of rules) {
      if (rule.cssRules && rule.cssRules.length) recolor(rule.cssRules);
      if (!rule.style) continue;
      for (const name of [...rule.style]) {
        const value = rule.style.getPropertyValue(name);
        const next = value.replace(/rgb\\(\\d+, \\d+, \\d+\\)/g,
            (color) => colors[color] || color);
        if (next !== value) {
          rule.style.setProperty(name, next,
              rule.style.getPropertyPriority(name));
        }
      }
    }
  };
  const done = window.__jjyyThemed = window.__jjyyThemed || new WeakSet();
  const apply = () => {
    if (!document.head) return;
    if (!document.getElementById('jjyy-theme')) {
      const style = document.createElement('style');
      style.id = 'jjyy-theme';
      style.textContent = css;
      document.head.append(style);
    }
    for (const sheet of document.styleSheets) {
      if (done.has(sheet)) continue;
      try {
        recolor(sheet.cssRules);
        done.add(sheet);
      } catch (_) {}
    }
  };
  apply();
  if (!window.__jjyyWatching && document.head) {
    window.__jjyyWatching = true;
    new MutationObserver((changes) => {
      for (const change of changes) {
        for (const node of change.addedNodes) {
          if (node.tagName === 'LINK') node.addEventListener('load', apply);
        }
      }
      apply();
    }).observe(document.head, {childList: true});
  }
})();
''';
}

const _accentColors = [
  '96, 91, 229', '64, 158, 255', '25, 81, 195', '25, 137, 250', //
  '68, 155, 241', '33, 108, 242', '14, 68, 177',
];
const _tintColors = [
  '235, 245, 255', '245, 249, 255', '246, 248, 255', '225, 242, 255', //
  '249, 252, 255',
];
const _pageColors = ['245, 248, 251', '247, 248, 250', '245, 245, 245'];
