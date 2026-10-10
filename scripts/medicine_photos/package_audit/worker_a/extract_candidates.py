"""Extract labelled official product cards; matching remains a review candidate."""
import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlsplit, parse_qsl, urlencode, urlunsplit

HERE = Path(__file__).parent
sys.path.insert(0, str(HERE.parent))
from audit import normalize


def candidate_key(name):
    """Drop a final ingredient note, retaining dosage and formulation for review."""
    name = re.sub(r'\([^()]*\)\s*$', '', name.strip())
    name = name.replace('®', '').replace('™', '')
    name = re.sub(r'(?<=\d)\s*mg\b', '밀리그램', name, flags=re.I)
    return normalize(name)


class Node:
    def __init__(self, tag='', attrs=None, parent=None):
        self.tag, self.attrs, self.parent = tag, attrs or {}, parent
        self.children, self.data = [], []

    def walk(self):
        yield self
        for child in self.children:
            yield from child.walk()

    def text(self):
        return ' '.join(' '.join(n.data) for n in self.walk()).strip()


class Tree(HTMLParser):
    def __init__(self):
        super().__init__()
        self.root = self.current = Node()

    def handle_starttag(self, tag, attrs):
        node = Node(tag, dict(attrs), self.current)
        self.current.children.append(node)
        if tag not in {'img', 'meta', 'link', 'br', 'hr', 'input', 'source', 'area', 'wbr'}:
            self.current = node

    def handle_endtag(self, tag):
        node = self.current
        while node.parent is not None:
            if node.tag == tag:
                self.current = node.parent
                return
            node = node.parent

    def handle_data(self, text):
        self.current.data.append(text)


def background_url(style):
    """Quoted CSS URLs can contain parentheses in the actual filename."""
    match = re.search(r"url\(\s*(['\"])(.*?)\1\s*\)", style)
    if match:
        return match[2]
    match = re.search(r'url\(\s*([^)]*?)\s*\)', style)
    return match[1] if match else None


def extract(url, html):
    if urlsplit(url).hostname == 'www.sinsinpas.net':
        tree = Tree(); tree.feed(html)
        output = []
        for card in tree.root.walk():
            if 'swiper-slide' not in card.attrs.get('class', '').split():
                continue
            photo = next((n for n in card.walk() if n.tag == 'img'
                          and n.attrs.get('src', '').startswith('/storage/product/')
                          and n.attrs.get('alt', '').strip()), None)
            detail = next((n.attrs['href'] for n in card.walk() if n.tag == 'a'
                           and n.attrs.get('href', '').startswith('/product/view.php?')), None)
            if photo is not None and detail:
                output.append({'productLabel': photo.attrs['alt'].strip(),
                               'imageUrl': urljoin(url, photo.attrs['src']),
                               'productUrl': urljoin(url, detail), 'listUrl': url})
        return output
    if urlsplit(url).hostname == 'agnewpharm.com' and urlsplit(url).path.rstrip('/') == '/Product':
        tree = Tree(); tree.feed(html)
        output = []
        for card in tree.root.walk():
            if 'post_link_wrap' not in card.attrs.get('class', '').split():
                continue
            title = next((n.text() for n in card.walk() if 'title-block' in n.attrs.get('class', '').split()), '')
            match = re.search(r'\[([^\]]+)\]\s*(?:전문|일반)의약품', title)
            src = next((background_url(n.attrs.get('style','')) for n in card.walk() if background_url(n.attrs.get('style',''))), '')
            if match and src:
                output.append({'productLabel':match.group(1), 'imageUrl':src, 'productUrl':urljoin(url,card.attrs['href']), 'listUrl':url})
        return output
    if urlsplit(url).hostname == 'bi-nex.com' and urlsplit(url).path == '/api/controller/user/getProductByUser.php':
        data = json.loads(html)
        return [{'productLabel': r['productNameKr'], 'imageUrl': r['productImageFile'], 'productUrl': 'https://www.bi-nex.com/syntheticMedicine/search/productname', 'listUrl': url, 'officialItemDetailUrl': r.get('productUrl', ''), 'apiProvenance': 'public product GET observed in main.1f8b4813.js'} for r in data.get('List', []) if r.get('productActiveStatus') == 'Y' and r.get('productImageFile') and r.get('productNameKr')]
    if urlsplit(url).hostname == '175.121.227.133' and '/api/product/' in url:
        payload = json.loads(html)
        category = urlsplit(url).path.split('/')[-1]
        if category not in {'prescription', 'otc'}:
            return []
        return [{'productLabel': r['name'],
                 'imageUrl': urljoin('http://www.pharmgenscience.com/', r['titleImageLink']),
                 'productUrl': f'http://www.pharmgenscience.com/kr/product/{category}/detail?num={r["id"]}',
                 'listUrl': url,
                 'apiProvenance': 'Official website JS chunk 9892-42e10be5920b8868.js module 18848 public GET baseURL'}
                for r in payload.get('data', []) if r.get('titleImageLink') and r.get('name')]
    host = urlsplit(url).hostname
    if 'taiguk.co.kr' in host and '/ajaxProductList.jsp?' in url:
        return [{'productLabel':r['sname'], 'imageUrl':'https://www.careshop.co.kr/eimages/display/' + r['pimg_sml'], 'productUrl':urljoin(url,'/product/view.jsp?pid=' + r['pid']), 'listUrl':url} for r in json.loads(html) if r.get('cid1') == 'A' and r.get('cid2') in {'A','B'} and r.get('pimg_sml') and r.get('sname')]
    if 'ilyang.co.kr' in host and '/api/product/information?' in url:
        data = json.loads(html)
        return [{'productLabel': r['name'], 'imageUrl': urljoin(url, '/download/information/' + str(r['id'])), 'productUrl': urljoin(url, '/product/information/detail/' + str(r['id'])), 'listUrl': url} for r in data.get('data', []) if r.get('category_sub_name') in {'전문', '일반'}]
    tree = Tree()
    tree.feed(html)
    output = []
    if 'telcon-pharm.com' in host:
        if not re.search(r'(?:\?|&)page_id=(?:3299|3697)(?:&|$)', url):
            return output
        for card in tree.root.walk():
            if card.tag != 'a' or 'av-masonry-entry' not in card.attrs.get('class', '').split():
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'h3'), '')
            src = next((background_url(n.attrs.get('style', '')) for n in nodes if 'av-masonry-image-container' in n.attrs.get('class', '').split()), '')
            if title and src and 'no-image' not in src:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':urljoin(url,card.attrs['href']), 'listUrl':url})
        return output
    if 'shpharm.co.kr' in host:
        if '/kor/product/list.php' not in url or 'gubun=1' not in url:
            return output
        for card in tree.root.walk():
            if 'box' not in card.attrs.get('class', '').split():
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'dt'), '')
            src = next((n.attrs.get('src', '') for n in nodes if n.tag == 'img' and '/data/goodsImages/' in n.attrs.get('src', '')), '')
            href = next((n.attrs.get('href', '') for n in nodes if n.tag == 'a' and 'view.php?idx=' in n.attrs.get('href', '')), '')
            if title and src and href:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':urljoin(url,href), 'listUrl':url})
        return output
    if 'dongbangftl.com' in host:
        if 'bo_table=e2' not in url:
            return output
        for card in tree.root.walk():
            if card.tag != 'li':
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'p'), '')
            src = next((n.attrs.get('src', '') for n in nodes if n.tag == 'img' and re.search(r'/e2_img[12]_\d+\.jpg', n.attrs.get('src', ''))), '')
            if title and src:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':url, 'listUrl':url})
        return output
    if 'corepharm.com' in host:
        if urlsplit(url).path != '/product/product.php':
            return output
        for card in tree.root.walk():
            if card.tag != 'dl':
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'h4'), '')
            src = next((background_url(n.attrs.get('style', '')) for n in nodes if '/admin/data/product2/' in n.attrs.get('style', '')), '')
            href = next((n.attrs.get('href', '') for n in nodes if n.tag == 'a' and 'ptype=view' in n.attrs.get('href', '')), '')
            if title and src and href:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':urljoin(url,href), 'listUrl':url})
        return output
    if 'optuspharm.com' in host:
        if urlsplit(url).path not in {'/sub/pro_pd.php', '/sub/otc_pd.php'}:
            return output
        for card in tree.root.walk():
            if 'thum' not in card.attrs.get('class', '').split():
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'h5' and 'title' in n.attrs.get('class', '').split()), '')
            src = next((n.attrs.get('src', '') for n in nodes if n.tag == 'img'), '')
            if title and re.search(r'/img/(?:pro_pd|otc_pd)/', src):
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':url, 'listUrl':url})
        return output
    if 'greenpharmaceutical.co.kr' in host:
        if '/product/product_list' not in url:
            return output
        for card in tree.root.walk():
            if card.tag != 'li':
                continue
            nodes = list(card.walk())
            kind = next((n.text() for n in nodes if 'cate' in n.attrs.get('class', '').split()), '')
            if kind not in {'전문의약품', '일반의약품'}:
                continue
            title = next((n.text() for n in nodes if 'tit' in n.attrs.get('class', '').split()), '')
            src = next((background_url(n.attrs.get('style', '')) for n in nodes if 'img-zone' in n.attrs.get('class', '').split()), None)
            link = next((n.attrs.get('href', '') for n in nodes if '/product/product_view/' in n.attrs.get('href', '')), '')
            if title and src and link:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':urljoin(url,link), 'listUrl':url})
        return output
    if 'kuhnil.co.kr' in host:
        if dict(parse_qsl(urlsplit(url).query)).get('prd_cate') != 'metier':
            return output
        for card in tree.root.walk():
            if 'product_box' not in card.attrs.get('class', '').split():
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if n.tag == 'h3'), '')
            src = next((background_url(n.attrs.get('style', '')) for n in nodes if 'img_box' in n.attrs.get('class', '').split()), None)
            link = next((n.attrs.get('href', '') for n in nodes if n.tag == 'a'), '')
            if title and src and '/_upload/product/' in urljoin(url, src) and 'product_view.php' in link:
                output.append({'productLabel': title, 'imageUrl': urljoin(url, src), 'productUrl': urljoin(url, link), 'listUrl': url})
        return output
    if 'kukjepharm.co.kr' in host and '/product/list' in url and 'new=2' in url:
        for card in tree.root.walk():
            if card.tag != 'li':
                continue
            nodes = list(card.walk())
            title = next((n.text() for n in nodes if 'tit' in n.attrs.get('class', '').split()), '')
            pic = next((n for n in nodes if 'tmb' in n.attrs.get('class', '').split()), None)
            src = background_url(pic.attrs.get('style', '')) if pic else None
            link = next((n.attrs['data-pop-href'] for n in nodes if n.attrs.get('data-pop-href')), '')
            if title and src and link:
                output.append({'productLabel':title, 'imageUrl':urljoin(url,src), 'productUrl':urljoin(url,link), 'listUrl':url})
        return output
    if 'dkpharm.co.kr' in host:
        for card in tree.root.walk():
            if card.tag != 'li':
                continue
            nodes = list(card.walk())
            kind = next((n.text() for n in nodes if 'product-list-text-3' in n.attrs.get('class', '').split()), '')
            if kind not in {'전문의약품', '일반의약품'}:
                continue
            title = next((n.text() for n in nodes if 'product-list-text-1' in n.attrs.get('class', '').split()), '')
            pic = next((n for n in nodes if 'product-list-img' in n.attrs.get('class', '').split()), None)
            src = background_url(pic.attrs.get('style', '')) if pic else None
            link = next((n.attrs['href'] for n in nodes if n.tag == 'a' and 'idx=' in n.attrs.get('href', '')), '')
            if title and src and link:
                output.append({'productLabel': title, 'imageUrl': urljoin(url, src), 'productUrl': urljoin(url, link), 'listUrl': url})
        return output
    if 'theu.co.kr' in host or 'ilhwa.co.kr' in host:
        for card in tree.root.walk():
            if 'ilhwa' in host:
                props = card.attrs.get('data-product-properties')
                if not props or urlsplit(url).path.rstrip('/') not in {'/140', '/141'}:
                    continue
                r = json.loads(props)
                output.append({'productLabel': r['name'], 'imageUrl': r['image_url'], 'productUrl': urljoin(url, '?idx=' + str(r['idx'])), 'listUrl': url})
            elif card.tag == 'a' and 'item' in card.attrs.get('class', '').split():
                nodes = list(card.walk())
                if not any(n.text() in {'전문의약품', '일반의약품'} for n in nodes if 'tag' in n.attrs.get('class', '').split()):
                    continue
                pic = next((n for n in nodes if 'pic' in n.attrs.get('class', '').split()), None)
                title = next((n.text() for n in nodes if 'txt1' in n.attrs.get('class', '').split()), '')
                src = background_url(pic.attrs.get('style', '')) if pic else None
                # Preserve list provenance: JS navigation alone is not a verified detail URL.
                if title and src:
                    output.append({'productLabel': title, 'imageUrl': urljoin(url, src), 'productUrl': url, 'listUrl': url})
        return output
    if 'etexpharm.co.kr' in host:
        if dict(parse_qsl(urlsplit(url).query)).get('cc') not in {'10', '11', '13'}:
            return output
        for image in tree.root.walk():
            if image.tag != 'img' or '/upload/catalogue/' not in image.attrs.get('src', ''):
                continue
            card = image.parent
            while card and not any('prd_tl' in n.attrs.get('class', '').split() for n in card.walk()):
                card = card.parent
            if not card:
                continue
            titles = [n for n in card.walk() if 'prd_tl' in n.attrs.get('class', '').split()]
            if len(titles) != 1:
                continue
            title = titles[0]
            parts = urlsplit(urljoin(url, title.attrs.get('href', '')))
            clean_query = urlencode([(k, v) for k, v in parse_qsl(parts.query) if k != 'PHPSESSID'])
            detail = urlunsplit((parts.scheme, parts.netloc, parts.path, clean_query, ''))
            output.append({'productLabel': title.text(), 'imageUrl': urljoin(url, image.attrs['src']), 'productUrl': detail, 'listUrl': url})
        return output
    if 'pharmbio.co.kr' in host:
        for card in tree.root.walk():
            if 'prod_item' not in card.attrs.get('class', '').split():
                continue
            nodes = list(card.walk())
            if any(set(n.attrs.get('class', '').split()) & {'c10', 'c11', 'c12'} for n in nodes):
                continue
            title = next((n.text() for n in nodes if 'subject' in n.attrs.get('class', '').split()), '')
            src = next((background_url(n.attrs.get('style', '')) for n in nodes if background_url(n.attrs.get('style', ''))), None)
            link = next((n.attrs['href'] for n in nodes if '/board/view/ph_pro/' in n.attrs.get('href', '')), '')
            if title and src and link:
                output.append({'productLabel': title, 'imageUrl': urljoin(url, src), 'productUrl': urljoin(url, link), 'listUrl': url})
        return output
    for image in tree.root.walk():
        src = image.attrs.get('data-src') or image.attrs.get('src', '')
        if image.tag != 'img' or not re.search(r'upload|data/file|data/sub021|user/attachment|bbs|product|ProdImage|d_fileinfo|pro_img|goodsImages|/cmm/FileDown|/component/board/', src, re.I):
            continue
        if 'kbpharm' in host and '/data/file/product01/' not in src:
            continue
        if 'dong-wha' in host and '/product/pimage/' not in src:
            continue
        parent = image.parent
        def is_card(node):
            classes = node.attrs.get('class', '').split()
            if 'samnam51.com' in host:
                return node.tag == 'table' and 'webzine_type2' in classes
            if 'medixpharm.com' in host:
                return node.tag == 'tr'
            if 'ilyangbio.co.kr' in host:
                return 'gall_li' in classes
            if 'hyundaipharm.co.kr' in host:
                return node.tag == 'table' and node.attrs.get('width') == '600'
            if 'aprogen-biologics.com' in host:
                return 'product_box' in classes
            if 'hutecs' in host:
                return 'gall_li' in classes
            if 'myunginph' in host:
                return 'photo_list' in classes
            if 'koreaprime' in host:
                return node.tag == 'tr'
            if 'hanlim.com' in host:
                return node.tag == 'tr' and 'product_12px' in classes
            if 'dhpharm.co.kr' in host:
                return 'product_box_warp' in classes
            if 'kolonpharma.co.kr' in host:
                return 'gall_box' in classes
            return node.attrs.get('data-prod-code') or node.tag == 'li'
        while parent and not is_card(parent):
            parent = parent.parent
        if not parent:
            continue
        nodes = list(parent.walk())
        title = image.attrs.get('alt', '').strip()
        if 'huvist.co.kr' in host:
            category = dict(parse_qsl(urlsplit(url).query)).get('ca_id', '')
            if '/sub02/list2.php' not in url or category not in {'10', '20', '30', '80', '70'} or '/data/product/' not in src:
                continue
            title = image.attrs.get('alt', '').strip()
        elif 'medixpharm.com' in host:
            if dict(parse_qsl(urlsplit(url).query)).get('bo_table') != 'product' or '/data/file/product/' not in src:
                continue
            title = next((n.text() for n in nodes if 'td_subject' in n.attrs.get('class', '').split()), '')
        elif 'samnam51.com' in host:
            if '/default/mp3/' not in url or '/component/board/' not in src:
                continue
            title = next((n.text() for n in nodes if 'news_title' in n.attrs.get('class', '').split()), '')
        elif 'cellixx.com' in host:
            if dict(parse_qsl(urlsplit(url).query)).get('bo_table') != 'product' or '/data/file/product/' not in src:
                continue
            title = next((n.text() for n in nodes if 'truncate' in n.attrs.get('class', '').split()), '')
        elif 'syntex.co.kr' in host:
            board = dict(parse_qsl(urlsplit(url).query)).get('bo_table')
            if board not in ('s3_1', 's3_2', 's3_3', 's3_4') or '/data/file/' not in src:
                continue
            title = next((n.text() for n in nodes if 'subject' in n.attrs.get('class', '').split()), '')
            if title.lower() == 'test':
                continue
        elif 'lgchem.com' in host:
            if '/product/life-sciences' not in url or '/upload/file/product/' not in src:
                continue
            title = next((n.attrs.get('title','') for n in nodes if n.tag == 'a' and n.attrs.get('title')), '')
        elif 'pmgpharm.co.kr' in host:
            if '/upload/product/' not in src:
                continue
            title = image.attrs.get('alt', '').strip()
        elif 'ilyangbio.co.kr' in host:
            if '/data/file/sub0301/' not in src:
                continue
            title = next((n.text() for n in nodes if 'gall_text_href' in n.attrs.get('class', '').split()), '')
        elif 'jwpharm.co.kr' in host:
            if '/data/file/product_' not in src or 'product_04' in src:
                continue
            title = next((n.text() for n in nodes if 'bo_tit' in n.attrs.get('class', '').split()), '')
        elif 'intropharm.com' in host:
            if dict(parse_qsl(urlsplit(url).query)).get('ca_id') != '10' or '/product/item/' not in src:
                continue
            title = next((n.text() for n in nodes if n.tag == 'b'), '')
        elif 'handok.co.kr' in host:
            if '/product/list/001/' not in url and '/product/list/002/' not in url:
                continue
            if '/uploads/product/' not in src:
                continue
            title = next((n.text() for n in nodes if 'title' in n.attrs.get('class', '').split()), '')
        elif 'kpscorp.co.kr' in host or 'keepsbiopharma.co.kr' in host:
            if '/_upload/product/' not in src:
                continue
            title = next((n.text() for n in nodes if n.tag == 'h5'), '')
        elif 'pharvis.co.kr' in host:
            if not any('의약품' in n.text() for n in nodes if 'category' in n.attrs.get('class', '').split()):
                continue
            title = image.attrs.get('alt', '').strip()
        elif 'whitels.co.kr' in host:
            title = next((n.text() for n in nodes if n.tag == 'dt'), '')
        elif 'hanall.com' in host:
            title = next((n.text() for n in nodes if 'tit' in n.attrs.get('class', '').split()), '')
        elif 'dalimpharm.co.kr' in host:
            if not any('wr_id=' in n.attrs.get('href', '') for n in nodes):
                continue
            title = next((n.text() for n in nodes if n.tag == 'span'), '')
        elif 'kyungnampharm.com' in host:
            if not any('일반의약품' in n.text() or '전문의약품' in n.text() for n in nodes if 't2' in n.attrs.get('class', '').split()):
                continue
            title = next((n.text() for n in nodes if 't1' in n.attrs.get('class', '').split()), '')
        elif 'aprogen-biologics.com' in host:
            title = next((n.text() for n in nodes if n.tag == 'span' and 'font-size:22px' in n.attrs.get('style', '')), '')
        elif 'inno-n.com' in host:
            title = next((n.text() for n in nodes if n.tag == 'strong' and 'title' in n.attrs.get('class', '').split()), '')
        elif 'koruspharm.co.kr' in host:
            if dict(parse_qsl(urlsplit(url).query)).get('ca_id') in {'c0', 'd0', 'j0'}:
                continue
            title = next((n.text() for n in nodes if 'tit' in n.attrs.get('class', '').split()), '')
        elif 'mmpharm.co.kr' in host:
            title = next((n.text() for n in nodes if 't2' in n.attrs.get('class', '').split()), '')
        elif 'hyundaipharm.co.kr' in host:
            if '/product/upload/' not in src or not re.search(r'\.(jpg|png|gif)$', src, re.I):
                continue
            title = next((n.text() for n in nodes if n.tag == 'strong'), '')
        elif 'shinpoong.co.kr' in host:
            title = image.attrs.get('title', '').strip()
        elif 'jw-pharma.co.kr' in host:
            if not any(n.text().strip() in {'전문의약품','일반의약품'} for n in nodes):
                continue
            title = image.attrs.get('alt','').strip()
        elif 'nexpharm.co.kr' in host:
            title = next((n.text() for n in nodes if 'prd-name' in n.attrs.get('class','').split()), '')
        elif 'kolonpharma.co.kr' in host:
            if not any(n.text() in {'전문의약품','일반의약품'} for n in nodes if 'bo_cate_link' in n.attrs.get('class','').split()):
                continue
            title = next((n.text() for n in nodes if 'gall_text_href' in n.attrs.get('class','').split()), '')
        elif 'celltrionph.com' in host:
            if not any(n.text() in {'전문의약품','일반의약품'} for n in nodes if 'product_classi' in n.attrs.get('class','').split()):
                continue
            title = next((n.text() for n in nodes if 'product_name' in n.attrs.get('class','').split()), '')
        elif 'hanlim.com' in host:
            title = next((n.text() for n in nodes if n.tag == 'a' and 'pd_no=' in n.attrs.get('href', '') and n.text()), '')
            title = re.sub(r'\s*\[.*\]\s*$', '', title)
        elif 'dhpharm.co.kr' in host:
            if not any(n.text().strip() in {'전문의약품','일반의약품'} for n in nodes):
                continue
            title = next((n.text() for n in nodes if n.tag == 'a' and 'DH_product_detail' in n.attrs.get('href', '') and n.text()), '')
        elif 'kbpharm' in host:
            title = next((n.text() for n in nodes if 'title' in n.attrs.get('class', '').split()), '')
        elif 'cmgpharma' in host:
            tags = [n.text().replace(' ', '') for n in nodes if 'product_card_tag' in n.attrs.get('class', '').split()]
            if tags and not any(t in {'전문의약품','일반의약품'} for t in tags):
                continue
            title = next((n.text() for n in nodes if 'product_card_name' in n.attrs.get('class', '').split()), '')
        elif 'nicepharma' in host:
            if not any('의약품' in n.text().replace(' ', '') for n in nodes if 'ico_type' in n.attrs.get('class', '').split()):
                continue
            title = next((n.text() for n in nodes if 't1' in n.attrs.get('class', '').split()), '')
        elif 'reyonpharm' in host:
            title = next((n.text() for n in nodes if 'prd_tit' in n.attrs.get('class', '').split()), '')
        elif 'whanin' in host:
            title = next((n.text() for n in nodes if n.tag == 'dt'), '')
        elif 'unimed' in host:
            title = re.sub(r'^(전문의약품|일반의약품|기타 & 의약외품|화장품류)\s*', '', parent.text()).strip()
        elif 'bukwang' in host:
            title = title or next((n.text() for n in nodes if n.tag == 'a'), '')
        elif 'hutecs' in host:
            title = next((n.text() for n in nodes if 'sub-t' in n.attrs.get('class', '').split()), '')
        elif 'ildong' in host:
            title = next((n.text() for n in nodes if n.tag == 'dt'), '')
        elif 'myunginph' in host:
            title = next((n.text() for n in nodes if 'photo_title' in n.attrs.get('class', '').split()), '')
        elif 'koreaprime' in host:
            title = next((n.text() for n in nodes if n.tag == 'a' and 'wr_id=' in n.attrs.get('href', '') and n.text().strip()), '')
        links = [urljoin(url, n.attrs['href']) for n in nodes if n.tag == 'a' and n.attrs.get('href') and not n.attrs['href'].startswith(('javascript:', '#'))]
        if 'intropharm.com' in host:
            links = [urlunsplit((p.scheme,p.netloc,p.path,urlencode([(k,v) for k,v in parse_qsl(p.query) if k != 'PHPSESSID']),p.fragment)) for p in map(urlsplit,links)]
        if 'inno-n.com' in host:
            links = [urljoin('https://www.inno-n.com/business/product/list', n.attrs['href']) for n in nodes if n.tag == 'a' and n.attrs.get('href') and not n.attrs['href'].startswith(('javascript:', '#'))]
        if 'handok.co.kr' in host:
            detail = next((n.attrs.get('onclick', '') for n in nodes if '/product/detail?idx=' in n.attrs.get('onclick', '')), '')
            match = re.search(r"location.href='([^']+)'", detail)
            links = [urljoin(url, match.group(1))] if match else []
        if parent.attrs.get('data-prod-code'):
            links = [urljoin(url, 'productView.do?prodCode=' + parent.attrs['data-prod-code'])]
        if title:
            output.append({'productLabel': ' '.join(title.split()), 'imageUrl': urljoin(url, src.strip()), 'productUrl': links[0] if links else url, 'listUrl': url})
    return output


def main():
    manufacturers = {'ckdpharm.com': '(주)종근당', 'hutecs.co.kr': '한국휴텍스제약(주)', 'myunginph.co.kr': '명인제약(주)', 'koreaprime.co.kr': '한국프라임제약(주)', 'ildong.com': '일동제약(주)', 'dong-wha.co.kr': '동화약품(주)', 'whanin.com': '환인제약(주)', 'bukwang.co.kr': '부광약품(주)', 'unimed.co.kr': '유니메드제약(주)', 'nicepharma.com': '고려제약(주)', 'reyonpharm.co.kr': '이연제약(주)', 'cmgpharma.co.kr': '(주)씨엠지제약', 'sspharm.co.kr': '삼성제약(주)', 'kbpharm.com': '경방신약(주)'}
    manufacturers.update({'ilyang.co.kr': '일양약품(주)', 'ilhwa.co.kr': '(주)일화', 'theu.co.kr': '주식회사더유제약', 'dkpharm.co.kr': '동국제약(주)'})
    manufacturers.update({'hanlim.com':'한림제약(주)', 'dhpharm.co.kr':'대화제약(주)'})
    manufacturers.update({'kukjepharm.co.kr':'국제약품(주)', 'celltrionph.com':'(주)셀트리온제약'})
    manufacturers.update({'kolonpharma.co.kr':'코오롱제약(주)'})
    manufacturers.update({'taiguk.co.kr':'태극제약(주)'})
    manufacturers.update({'nexpharm.co.kr':'(주)넥스팜코리아'})
    manufacturers.update({'jw-pharma.co.kr':'제이더블유중외제약(주)'})
    manufacturers.update({'shinpoong.co.kr':'신풍제약(주)', 'pharmbio.co.kr':'(주)한국팜비오'})
    manufacturers.update({'etexpharm.co.kr':'(주)테라젠이텍스'})
    manufacturers.update({'hyundaipharm.co.kr':'현대약품(주)'})
    manufacturers.update({'mmpharm.co.kr':'명문제약(주)'})
    manufacturers.update({'inno-n.com':'에이치케이이노엔(주)', 'koruspharm.co.kr':'한국코러스(주)'})
    manufacturers.update({'175.121.227.133':'(주)팜젠사이언스'})
    manufacturers.update({'aprogen-biologics.com':'(주)에이프로젠바이오로직스'})
    manufacturers.update({'kyungnampharm.com':'경남제약(주)'})
    manufacturers.update({'hanall.com':'한올바이오파마(주)', 'dalimpharm.co.kr':'(주)다림바이오텍'})
    manufacturers.update({'pharvis.co.kr':'(주)한국파비스제약', 'whitels.co.kr':'(주)화이트생명과학'})
    manufacturers.update({'kpscorp.co.kr':'(주)킵스바이오파마', 'keepsbiopharma.co.kr':'(주)킵스바이오파마'})
    manufacturers.update({'bi-nex.com':'(주)바이넥스'})
    manufacturers.update({'handok.co.kr':'(주)한독'})
    manufacturers.update({'jwpharm.co.kr':'정우신약(주)', 'intropharm.com':'(주)인트로바이오파마'})
    manufacturers.update({'ilyangbio.co.kr':'일양바이오팜(주)'})
    manufacturers.update({'pmgpharm.co.kr':'(주)한국피엠지제약'})
    manufacturers.update({'agnewpharm.com':'안국뉴팜(주)'})
    manufacturers.update({'lgchem.com':'(주)엘지화학'})
    manufacturers.update({'syntex.co.kr':'한국신텍스제약(주)', 'cellixx.com':'(주)셀릭스'})
    manufacturers.update({'samnam51.com':'삼남제약(주)'})
    manufacturers.update({'kuhnil.co.kr':'건일제약(주)'})
    manufacturers.update({'medixpharm.com':'메딕스제약(주)'})
    manufacturers.update({'huvist.co.kr':'(주)휴비스트제약'})
    manufacturers.update({'greenpharmaceutical.co.kr':'(주)그린제약'})
    manufacturers.update({'optuspharm.com':'(주)옵투스제약'})
    manufacturers.update({'corepharm.com':'(주)코아팜바이오'})
    manufacturers.update({'dongbangftl.com':'동방에프티엘(주)'})
    manufacturers.update({'shpharm.co.kr':'(주)새한제약'})
    manufacturers.update({'telcon-pharm.com':'(주)텔콘알에프제약'})
    manufacturers.update({'sinsinpas.net':'신신제약(주)'})
    photos = json.loads((HERE.parents[3] / 'apps/patient_app/assets/data/medicine_photos.json').read_text())['items']
    index = {}
    for item in photos:
        index.setdefault((item['manufacturer'], candidate_key(item['name'])), []).append(item['itemSeq'])
    easy = json.loads((HERE.parent / 'easy_target_snapshot.json').read_text())
    for item in easy:
        index.setdefault((item['entpName'], candidate_key(item['itemName'])), []).append(item['itemSeq'])
    candidates = {}
    for page in json.loads((HERE / 'fetch_log.json').read_text()):
        if page['status'] != 'ok':
            continue
        host = urlsplit(page['url']).hostname
        if 'dong-wha' in host and '/product/list_sub.asp' not in page['url']:
            continue  # Home-page banners are not product cards.
        if 'celltrionph.com' in host and '/ko-kr/product/introduce?' not in page['url']:
            continue
        maker = next((v for k, v in manufacturers.items() if host == k or host.endswith('.' + k)), None)
        if not maker:
            continue
        for row in extract(page['url'], (HERE / 'pages' / page['file']).read_text()):
            label = re.sub(r'^\((?:OTC|ETC)\)\s*', '', row['productLabel'])
            if '\ufffd' in label:
                continue  # Damaged legacy decoding cannot establish product identity.
            possible = sorted(set(index.get((maker, candidate_key(label)), [])))
            if 'lgchem.com' in host and not possible and not re.search(r'(?:정|주|액|패취)(?:\s*\d+IU)?$', row['productLabel']):
                continue  # Life sciences also includes devices and raw materials.
            if 'jw-pharma.co.kr' in host and not possible:
                continue  # Group website also contains other JW companies' products.
            if 'hyundaipharm.co.kr' in host and not possible:
                continue  # This medicine list also contains hair dye and dressings.
            if 'inno-n.com' in host and not possible and not re.search(r'bpc_cd=P1', row['productUrl']):
                continue  # P2 includes foods and cosmetics, not just medicines.
            row.update(manufacturer=maker, possibleItemSeqs=possible, identityStatus='ambiguous_name_candidates' if len(possible) > 1 else 'candidate_name_only', matchingEvidence='same manufacturer and exact product/dose/form key; final ingredient note omitted, mg spelling normalized; not an approved code match', rightsStatus='unreviewed', photoType='unreviewed')
            candidates[(maker, row['imageUrl'], row['productLabel'])] = row
    rows = list(candidates.values())
    (HERE / 'candidates.json').write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n')
    print('labelled image candidates', len(rows), 'exact normalized-name candidate links', sum(bool(r['possibleItemSeqs']) for r in rows))


if __name__ == '__main__':
    main()
