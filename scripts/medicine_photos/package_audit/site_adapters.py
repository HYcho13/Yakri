"""Decode public product navigation; never execute page scripts or infer drug identity."""
import re
from html import unescape
from urllib.parse import parse_qs, urlencode, urljoin, urlsplit, urlunsplit

from audit import Page


def text_content(html):
    return ' '.join(unescape(re.sub(r'<[^>]+>', ' ', html)).split())


def query_url(url, **values):
    parts = urlsplit(url)
    query = parse_qs(parts.query, keep_blank_values=True)
    query.update({key: [str(value)] for key, value in values.items()})
    return urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(query, doseq=True), ''))


def extract(url, html):
    """Return explicitly labelled product images and navigation found in site HTML."""
    host = urlsplit(url).hostname
    images, links = [], []
    if host == 'www.daewonpharm.com' and '/products/sub02_01.jsp' in url:
        for figure in re.findall(r'<figure\b[^>]*>(.*?)</figure>', html, re.S | re.I):
            title = re.search(r'<h3\b[^>]*>(.*?)</h3>', figure, re.S | re.I)
            if not title:
                continue
            page = Page()
            page.feed(figure)
            images.extend((src.strip(), text_content(title.group(1))) for src, _ in page.images
                          if '/upload/product/' in src)
            links.extend(page.links)
        # The public paging forms contain explicit Page values, including the final page.
        pages = [int(value) for value in re.findall(
            r'name=["\']Page["\'][^>]*value=["\'](\d+)["\']', html, re.I)]
        if pages:
            links.extend(query_url(url, Page=page) for page in range(1, max(pages) + 1))
    elif host == 'www.dong-wha.co.kr' and '/product/list_sub.asp' in url:
        for item in re.findall(r'<li\b[^>]*>(.*?)</li>', html, re.S | re.I):
            view = re.search(r"view\('(?P<id>\d+)','(?P<b>\d+)','(?P<s>\d+)'\)", item)
            if not view:
                continue
            page = Page()
            page.feed(item)
            images.extend((src.strip(), alt.strip()) for src, alt in page.images
                          if '/product/pimage/' in src)
            links.append(urljoin(url, 'content.asp?' + urlencode(
                {'t_idx': view['id'], 't_page': 1, 'b': view['b'], 's': view['s']})))
        pages = [int(value) for value in re.findall(r'javascript:page\((\d+)\)', html)]
        links.extend(query_url(url, t_page=page) for page in pages)
    elif host == 'www.ckdpharm.com' and '/product/productList.do' in url:
        # prodCode is the manufacturer's navigation code, not the MFDS itemSeq.
        codes = re.findall(r'data-prod-code=["\']([A-Za-z0-9]+)["\']', html)
        links.extend(urljoin(url, 'productView.do?prodCode=' + code) for code in codes)
    return images, links
