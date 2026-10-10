export type LegalDocumentName = 'terms' | 'privacy';
export type LegalDocument = {
  title: string;
  effectiveDate: string;
  version: string;
  notice: string;
  sections: Array<{ heading: string; paragraphs: string[]; items: string[] }>;
};

export interface LegalDocumentRepository {
  load(document: LegalDocumentName, signal?: AbortSignal): Promise<LegalDocument>;
}

export function legalDocumentUrl(document: LegalDocumentName): string {
  return `#/legal/${document}`;
}

function isTextList(value: unknown): value is string[] {
  return Array.isArray(value) && value.every((entry) => typeof entry === 'string');
}

function isDocument(value: unknown): value is LegalDocument {
  if (!value || typeof value !== 'object') return false;
  const doc = value as Partial<LegalDocument>;
  return typeof doc.title === 'string' && typeof doc.effectiveDate === 'string'
    && typeof doc.version === 'string' && Boolean(doc.version) && typeof doc.notice === 'string'
    && Array.isArray(doc.sections) && doc.sections.length > 0 && doc.sections.every((section) =>
      section && typeof section.heading === 'string' && isTextList(section.paragraphs) && isTextList(section.items));
}

export class RemoteLegalDocumentRepository implements LegalDocumentRepository {
  constructor(private readonly projectUrl: string) {}

  async load(document: LegalDocumentName, signal?: AbortSignal): Promise<LegalDocument> {
    const response = await fetch(`${this.projectUrl}/functions/v1/legal/${document}?format=json`, {
      signal, cache: 'no-store', headers: { Accept: 'application/json' },
    });
    if (!response.ok) throw new Error('문서를 불러오지 못했어요. 잠시 후 다시 시도해 주세요.');
    if (!response.headers.get('content-type')?.includes('application/json')) {
      throw new Error('문서 형식을 확인하지 못했어요. 다시 시도해 주세요.');
    }
    const documentData: unknown = await response.json();
    if (!isDocument(documentData)) throw new Error('문서 내용을 확인하지 못했어요. 다시 시도해 주세요.');
    return documentData;
  }
}

export function createConfiguredLegalDocumentRepository(): LegalDocumentRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  return url?.startsWith('https://') ? new RemoteLegalDocumentRepository(url) : null;
}
