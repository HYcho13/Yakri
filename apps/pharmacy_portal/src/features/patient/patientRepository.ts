import { sharedSupabaseClient } from '../../services/supabaseClient';
import { type SupabaseClient } from '@supabase/supabase-js';

export type MedicineResult = {
  productCode: string;
  displayName: string;
  ingredientName: string | null;
  dosageForm: string | null;
  strength: string | null;
  manufacturer: string | null;
};

export type NearbyPharmacy = {
  pharmacyId: string;
  displayName: string;
  address: string;
  phoneNumber: string | null;
  distanceMeters: number;
};

export type PharmacyRegion = {
  regionLabel: string;
  latitude: number;
  longitude: number;
  pharmacyCount: number;
};

export interface PatientRepository {
  searchMedicines(query: string): Promise<MedicineResult[]>;
  listNearbyPharmacies(
    latitude: number,
    longitude: number,
    radiusMeters: number,
  ): Promise<NearbyPharmacy[]>;
  listPharmacyRegions(): Promise<PharmacyRegion[]>;
}

export function createConfiguredPatientRepository(): PatientRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const publishableKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  if (!url || !publishableKey) return null;
  return new SupabasePatientRepository(sharedSupabaseClient(url, publishableKey));
}

type Row = Record<string, unknown>;

class SupabasePatientRepository implements PatientRepository {
  private readonly searches = new Map<string, Promise<MedicineResult[]>>();
  constructor(private readonly client: SupabaseClient) {}

  async searchMedicines(query: string): Promise<MedicineResult[]> {
    const trimmed = query.trim();
    if (trimmed.length < 2) return [];
    const existing = this.searches.get(trimmed);
    if (existing) return existing;
    const pending = this.fetchMedicines(trimmed);
    this.searches.set(trimmed, pending);
    try {
      return await pending;
    } finally {
      this.searches.delete(trimmed);
    }
  }

  private async fetchMedicines(trimmed: string): Promise<MedicineResult[]> {
    const { data, error } = await this.client.rpc('search_medicines', {
      search_query: trimmed,
      result_limit: 20,
    });
    if (error) throw new Error('약품 검색에 실패했어요. 잠시 후 다시 시도해 주세요.');
    return ((data ?? []) as Row[]).map((row) => ({
      productCode: String(row.product_code),
      displayName: String(row.display_name),
      ingredientName: row.ingredient_name ? String(row.ingredient_name) : null,
      dosageForm: row.dosage_form ? String(row.dosage_form) : null,
      strength: row.strength ? String(row.strength) : null,
      manufacturer: row.manufacturer ? String(row.manufacturer) : null,
    }));
  }

  async listNearbyPharmacies(
    latitude: number,
    longitude: number,
    radiusMeters: number,
  ): Promise<NearbyPharmacy[]> {
    const { data, error } = await this.client.rpc('list_nearby_participating_pharmacies', {
      requested_latitude: latitude,
      requested_longitude: longitude,
      requested_radius_meters: radiusMeters,
    });
    if (error) throw new Error('주변 참여 약국을 불러오지 못했어요.');
    // 정렬은 서버가 책임진다. 클라이언트에서 순서를 바꾸지 않는다.
    return ((data ?? []) as Row[]).map((row) => ({
      pharmacyId: String(row.pharmacy_id),
      displayName: String(row.display_name),
      address: String(row.address),
      phoneNumber: row.phone_number ? String(row.phone_number) : null,
      distanceMeters: Number(row.distance_meters),
    }));
  }

  async listPharmacyRegions(): Promise<PharmacyRegion[]> {
    const { data, error } = await this.client.rpc('list_pharmacy_regions');
    if (error) throw new Error('지역 목록을 불러오지 못했어요.');
    return ((data ?? []) as Row[]).map((row) => ({
      regionLabel: String(row.region_label),
      latitude: Number(row.latitude),
      longitude: Number(row.longitude),
      pharmacyCount: Number(row.pharmacy_count),
    }));
  }
}
