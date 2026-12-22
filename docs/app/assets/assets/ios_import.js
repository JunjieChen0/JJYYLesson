// JJYY课表：在已登录的教务页面上读取课表，交给快捷指令复制。
// 只读取课表和教学周历，不读取账号密码，也不向其他网站发送任何内容。
(async () => {
  const VERSION = 1;
  const MAX_PAGES = 20;

  const decode = (buffer) => {
    try {
      return new TextDecoder('utf-8', { fatal: true }).decode(buffer);
    } catch (e) {
      return new TextDecoder('gbk').decode(buffer);
    }
  };

  try {
    const at = location.pathname.indexOf('/njlgdx/');
    if (at < 0) throw new Error('请先在 Safari 打开并登录教务系统');
    const base = location.origin + location.pathname.slice(0, at) + '/njlgdx/';

    const load = async (path, fields) => {
      const response = await fetch(base + path, {
        credentials: 'include',
        ...(fields && { method: 'POST', body: new URLSearchParams(fields) }),
      });
      if (!response.ok) throw new Error('教务页面返回 ' + response.status);
      const html = decode(await response.arrayBuffer());
      return new DOMParser().parseFromString(html, 'text/html');
    };

    // 只摘取需要的元素，页面上的姓名、学号等不会被复制。
    const pick = (doc, selector) => {
      const element = doc.querySelector(selector);
      if (!element) return '';
      const copy = element.cloneNode(true);
      copy.querySelectorAll('input, script, style').forEach((e) => e.remove());
      return copy.outerHTML;
    };
    const TERM = 'select[name="xnxq01id"], #xnxq01id';
    const pageCount = (doc) => {
      const match = /共\s*(\d+)\s*页/.exec(doc.body.textContent);
      return match ? Number(match[1]) : 1;
    };
    const extract = (doc) =>
      '<html><body>' + pick(doc, TERM) + pick(doc, '#kbtable') +
      pick(doc, '#dataList') +
      '<div id="PagingControl1_divOuterClass">共 ' + pageCount(doc) +
      ' 页</div></body></html>';

    const schedulePath = 'xskb/xskb_list.do?Ves632DSdyV=NEW_XSD_PYGL';
    const doc = await load(schedulePath);
    if (!doc.querySelector('#kbtable')) {
      throw new Error(
        doc.body.textContent.includes('评教')
          ? '教务要求先完成评教才能查看课表'
          : '没有读到课表，请确认已登录教务系统',
      );
    }
    const pages = { schedule: extract(doc) };

    const term = doc.querySelector(TERM);
    const options = term ? [...term.options].map((o) => o.value) : [];
    const semester = (term && term.value) || options.find((v) => v) || '';
    const form = term && term.closest('form');
    const fields = form ? Object.fromEntries(new FormData(form)) : {};
    const count = Math.min(pageCount(doc), MAX_PAGES);
    for (let page = 2; page <= count; page++) {
      const detail = await load(schedulePath, {
        ...fields,
        xnxq01id: semester,
        zc: '',
        pageIndex: String(page),
      });
      pages['schedule' + page] = extract(detail);
    }

    try {
      const calendar = await load(
        'jxzl/jxzl_query?Ves632DSdyV=NEW_XSD_WDZM',
        { xnxq01id: semester },
      );
      pages.calendar =
        '<html><body>' + pick(calendar, '#kbtable') + '</body></html>';
    } catch (e) {
      // 没有周历仍可导入课表，只是开学日期要在 App 里设置。
    }

    completion(
      JSON.stringify({
        jjyyImport: VERSION,
        capturedAt: new Date().toISOString(),
        pages,
      }),
    );
  } catch (e) {
    completion('JJYY导入失败：' + (e && e.message ? e.message : e));
  }
})();
