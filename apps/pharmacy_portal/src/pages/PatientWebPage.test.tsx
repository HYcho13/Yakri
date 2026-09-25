// @vitest-environment jsdom

import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import type {
  MedicineResult,
  NearbyPharmacy,
  PatientRepository,
  PharmacyRegion,
} from '../features/patient/patientRepository';
import { PatientWebPage } from './PatientWebPage';

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
});

const TYLENOL: MedicineResult = {
  productCode: '641900012',
  displayName: '타이레놀8시간이알서방정(아세트아미노펜)_(0.65g/1정)',
  ingredientName: '아세트아미노펜',
  dosageForm: '정제',
  strength: '500mg',
  manufacturer: '한국얀센',
};

// 서버가 이미 거리 오름차순으로 정렬해서 준다. 화면은 이 순서를 그대로 지켜야 한다.
const NEARBY: NearbyPharmacy[] = [
  {
    pharmacyId: 'a',
    displayName: '역삼온누리약국',
    address: '서울 강남구 테헤란로 1',
    phoneNumber: '02-555-1234',
    distanceMeters: 180,
  },
  {
    pharmacyId: 'b',
    displayName: '강남밝은약국',
    address: '서울 강남구 테헤란로 22',
    phoneNumber: null,
    distanceMeters: 1240,
  },
];

const REGIONS: PharmacyRegion[] = [
  { regionLabel: '서울특별시 강남구', latitude: 37.4979, longitude: 127.0276, pharmacyCount: 34 },
  { regionLabel: '세종특별자치시', latitude: 36.48, longitude: 127.289, pharmacyCount: 12 },
];

class FakePatientRepository implements PatientRepository {
  listCalls: Array<{ latitude: number; longitude: number; radiusMeters: number }> = [];
  searchCalls: string[] = [];

  constructor(
    private readonly nearby: NearbyPharmacy[] = NEARBY,
    private readonly medicine: MedicineResult = TYLENOL,
  ) {}

  async searchMedicines(query: string): Promise<MedicineResult[]> {
    this.searchCalls.push(query);
    return [this.medicine];
  }

  async listPharmacyRegions(): Promise<PharmacyRegion[]> {
    return REGIONS;
  }

  async listNearbyPharmacies(
    latitude: number,
    longitude: number,
    radiusMeters: number,
  ): Promise<NearbyPharmacy[]> {
    this.listCalls.push({ latitude, longitude, radiusMeters });
    return this.nearby;
  }
}

/** getCurrentPosition의 성공 콜백을 즉시 호출하는 스텁을 설치한다. */
function stubGeolocationSuccess(latitude: number, longitude: number) {
  vi.stubGlobal('navigator', {
    ...navigator,
    geolocation: {
      getCurrentPosition: (onSuccess: PositionCallback) => {
        onSuccess({ coords: { latitude, longitude } } as GeolocationPosition);
      },
    },
  });
}

/** 항상 실패 콜백을 호출하는 스텁을 설치한다. */
function stubGeolocationFailure(code: number) {
  vi.stubGlobal('navigator', {
    ...navigator,
    geolocation: {
      getCurrentPosition: (_onSuccess: PositionCallback, onError: PositionErrorCallback) => {
        onError({ code, PERMISSION_DENIED: 1 } as GeolocationPositionError);
      },
    },
  });
}

async function searchSelectAndLocate() {
  fireEvent.change(screen.getByLabelText('처방전에서 확인한 약품명'), {
    target: { value: '타이레놀' },
  });
  fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
  fireEvent.click(await screen.findByRole('button', { name: '선택' }));
  fireEvent.click(await screen.findByRole('button', { name: '내 위치 사용하기' }));
}

describe('PatientWebPage', () => {
  it('뒤에 추가 괄호가 있는 규격도 약 이름 아래로 분리한다', async () => {
    const medicine = {
      ...TYLENOL,
      displayName: '어린이타이레놀현탁액(아세트아미노펜)_(16g/500mL)(무색소)',
    };
    render(<PatientWebPage repository={new FakePatientRepository(NEARBY, medicine)} />);

    fireEvent.change(screen.getByLabelText('처방전에서 확인한 약품명'), {
      target: { value: '타이레놀' },
    });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    fireEvent.click(await screen.findByRole('button', { name: '선택' }));

    expect(screen.getByRole('heading', { name: '어린이타이레놀현탁액(아세트아미노펜)' })).toBeTruthy();
    expect(screen.getByText(/16g\/500mL\(무색소\) · 정제 · 한국얀센/)).toBeTruthy();
  });

  it('약품을 고른 뒤 위치를 허용하면 주변 약국을 서버 순서 그대로 보여준다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} />);

    await searchSelectAndLocate();

    await waitFor(() =>
      expect(repository.listCalls).toEqual([
        { latitude: 37.4979, longitude: 127.0276, radiusMeters: 1500 },
      ]),
    );
    expect(await screen.findByText('주변 약국 2곳을 찾았어요')).toBeTruthy();

    const names = screen
      .getAllByRole('listitem')
      .map((item) => item.querySelector('strong')?.textContent);
    expect(names).toEqual(['역삼온누리약국', '강남밝은약국']);
    expect(screen.getByText('서울 강남구 테헤란로 1')).toBeTruthy();
    expect(screen.getByText('타이레놀8시간이알서방정(아세트아미노펜)')).toBeTruthy();
    expect(screen.getByText(/0.65g\/1정 · 정제 · 한국얀센/)).toBeTruthy();
  });

  it('거리는 1km를 기준으로 m와 km 표기를 나눈다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    expect(await screen.findByText('180m')).toBeTruthy();
    expect(screen.getByText('1.2km')).toBeTruthy();
  });

  it('전화번호가 있는 약국만 전화 링크를 건다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    const links = await screen.findAllByRole('link');
    expect(links.map((link) => link.getAttribute('href'))).toEqual(['tel:02-555-1234']);
  });

  it('참여 약국이 없으면 빈 상태를 보여준다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage repository={new FakePatientRepository([])} />);

    await searchSelectAndLocate();

    expect(await screen.findByText('이 주변엔 표시할 약국이 없어요')).toBeTruthy();
  });

  it('위치 권한이 거부되면 사유를 설명하고 재시도를 제공한다', async () => {
    stubGeolocationFailure(1);
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} />);

    await searchSelectAndLocate();

    expect(await screen.findByText(/위치 권한이 거부됐어요/)).toBeTruthy();
    expect(screen.getByRole('button', { name: '다시 시도' })).toBeTruthy();
    expect(repository.listCalls).toEqual([]);
  });

  it('위치 확보 실패는 권한 거부와 다른 안내를 보여준다', async () => {
    stubGeolocationFailure(3);
    render(<PatientWebPage repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    expect(await screen.findByText(/위치를 가져오지 못했어요/)).toBeTruthy();
  });

  it('위치를 거부해도 지역을 골라 약국을 찾을 수 있다', async () => {
    stubGeolocationFailure(1);
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} />);

    await searchSelectAndLocate();
    expect(await screen.findByText(/위치 권한이 거부됐어요/)).toBeTruthy();

    fireEvent.click(await screen.findByRole('button', { name: '지역 목록 불러오기' }));
    const select = await screen.findByLabelText('지역 선택');
    fireEvent.change(select, { target: { value: '서울특별시 강남구' } });

    // 지역 중심은 기기 위치보다 넓은 반경(5km)으로 조회해야 의미가 있다.
    await waitFor(() =>
      expect(repository.listCalls).toEqual([
        { latitude: 37.4979, longitude: 127.0276, radiusMeters: 5000 },
      ]),
    );
    expect(await screen.findByText(/서울특별시 강남구 중심/)).toBeTruthy();
  });

  it('지역 기준일 때 거리 기준이 내 위치가 아님을 알린다', async () => {
    stubGeolocationFailure(1);
    render(<PatientWebPage repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();
    fireEvent.click(await screen.findByRole('button', { name: '지역 목록 불러오기' }));
    fireEvent.change(await screen.findByLabelText('지역 선택'), {
      target: { value: '서울특별시 강남구' },
    });

    expect(await screen.findByText(/선택한 지역의 중심점에서 잰 거리/)).toBeTruthy();
  });

  it('두 글자 이상 입력하면 추천 목록을 띄우고 선택하면 바로 반영한다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage repository={new FakePatientRepository()} />);

    fireEvent.change(screen.getByLabelText('처방전에서 확인한 약품명'), {
      target: { value: '타이레놀' },
    });

    const option = await screen.findByRole('option');
    fireEvent.click(within(option).getByRole('button'));

    expect(await screen.findByText('선택한 약품')).toBeTruthy();
  });

  it('한 글자만 입력하면 추천을 조회하지 않는다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} />);

    fireEvent.change(screen.getByLabelText('처방전에서 확인한 약품명'), { target: { value: '타' } });

    await new Promise((resolve) => setTimeout(resolve, 400));
    expect(repository.searchCalls).toEqual([]);
    expect(screen.queryByRole('listbox')).toBeNull();
  });

  it('한글 조합 중에는 추천을 조회하지 않는다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} />);

    const input = screen.getByLabelText('처방전에서 확인한 약품명');
    fireEvent.compositionStart(input);
    fireEvent.change(input, { target: { value: '타이렐' } });

    await new Promise((resolve) => setTimeout(resolve, 400));
    expect(repository.searchCalls).toEqual([]);
  });
});
