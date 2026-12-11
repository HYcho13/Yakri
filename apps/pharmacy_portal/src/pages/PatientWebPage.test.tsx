// @vitest-environment jsdom

import { act, cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import type { PatientAccount, PatientAccountRepository } from '../features/patient/patientAccountRepository';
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

it('서버 시연도 로그인 전에는 계정 화면을 펼치고 검색을 차단한다', async () => {
  const previous = window.location.href;
  window.history.replaceState({}, '', '/?presentation=live#/web?view=patient');
  try {
    render(<PatientWebPage repository={null} accountRepository={acceptedAccountRepository({ currentUser: async () => null })} />);
    expect(await screen.findByRole('heading', { name: '로그인' })).toBeTruthy();
    expect(screen.getByText('내 계정 및 설정').closest('details')?.open).toBe(true);
    expect(screen.queryByRole('heading', { name: '어떤 약을 찾고 있나요?' })).toBeNull();
  } finally { cleanup(); window.history.replaceState({}, '', previous); }
});

it('서버 시연은 동의 확인 뒤 계정을 접고 기존 검색 화면을 연다', async () => {
  const previous = window.location.href;
  window.history.replaceState({}, '', '/?presentation=live#/web?view=patient');
  try {
    render(<PatientWebPage repository={null} accountRepository={acceptedAccountRepository()} />);
    await screen.findByRole('heading', { name: '어떤 약을 찾고 있나요?' });
    expect(screen.getByText('내 계정 및 설정').closest('details')?.open).toBe(false);
    expect(screen.getByRole('heading', { name: '필요한 약,방문 전에 확인해요.' })).toBeTruthy();
  } finally { cleanup(); window.history.replaceState({}, '', previous); }
});


function acceptedAccountRepository(overrides: Partial<PatientAccountRepository> = {}): PatientAccountRepository {
  return {
    currentUser: async () => ({ id: 'member-1', email: 'member@example.test' }),
    watchAuth: () => () => {},
    displayName: async () => '',
    hasMedicationSyncConsent: async () => false,
    hasRequiredAgreements: async () => true,
    legalUrl: () => '#',
    ...overrides,
  } as PatientAccountRepository;
}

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
  fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), {
    target: { value: '타이레놀' },
  });
  fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
  fireEvent.click(await screen.findByRole('button', { name: '선택' }));
  fireEvent.click(await screen.findByRole('button', { name: '내 위치 사용하기' }));
}

describe('PatientWebPage', () => {
  it('키보드로 검색 후보를 선택하고 다른 약 찾기로 입력을 초기화한다', async () => {
    render(<PatientWebPage repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository()} />);
    const input = await screen.findByRole('combobox');
    expect((screen.getByRole('button', { name: '약품 찾기' }) as HTMLButtonElement).disabled).toBe(true);
    fireEvent.change(input, { target: { value: '타이레놀' } });
    const option = await screen.findByRole('option');
    fireEvent.keyDown(input, { key: 'ArrowDown' });
    expect(input.getAttribute('aria-activedescendant')).toBe(option.id);
    fireEvent.keyDown(input, { key: 'Enter' });
    expect(screen.getByText('선택한 약품')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: '다른 약 찾기' }));
    expect((input as HTMLInputElement).value).toBe('');
    expect(document.activeElement).toBe(input);
    expect(screen.queryByText('선택한 약품')).toBeNull();
  });

  it('한글 조합을 마치면 같은 입력값으로 자동완성을 시작한다', async () => {
    const repository = new FakePatientRepository();
    render(<PatientWebPage repository={repository} accountRepository={acceptedAccountRepository()} />);
    const input = await screen.findByRole('combobox');
    fireEvent.compositionStart(input);
    fireEvent.change(input, { target: { value: '타이레놀' } });
    fireEvent.keyDown(input, { key: 'Enter', isComposing: true });
    expect(repository.searchCalls).toEqual([]);
    fireEvent.compositionEnd(input);
    expect(await screen.findByRole('option')).toBeTruthy();
    expect(repository.searchCalls).toEqual(['타이레놀']);
  });

  it('입력 변경은 늦게 도착한 이전 검색 결과를 무시한다', async () => {
    let finish!: (results: MedicineResult[]) => void;
    const repository = new FakePatientRepository();
    repository.searchMedicines = () => new Promise((resolve) => { finish = resolve; });
    render(<PatientWebPage repository={repository} accountRepository={acceptedAccountRepository()} />);
    const input = await screen.findByRole('combobox');
    fireEvent.change(input, { target: { value: '이전약' } });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    fireEvent.change(input, { target: { value: '새약' } });
    await act(async () => finish([TYLENOL]));
    expect(screen.queryByText('1개 약품을 찾았어요')).toBeNull();
  });

  it('검색 오류를 같은 입력값으로 다시 시도한다', async () => {
    const repository = new FakePatientRepository();
    repository.searchMedicines = vi.fn().mockRejectedValueOnce(new Error('연결 실패')).mockResolvedValueOnce([TYLENOL]);
    render(<PatientWebPage repository={repository} accountRepository={acceptedAccountRepository()} />);
    const input = await screen.findByRole('combobox');
    fireEvent.change(input, { target: { value: '타이레놀' } });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    fireEvent.click(await screen.findByRole('button', { name: '다시 검색' }));
    expect(await screen.findByText('1개 약품을 찾았어요')).toBeTruthy();
  });
  it('비로그인 상태에서는 기존 계정 영역만 표시하고 검색을 숨긴다', async () => {
    const accountRepository = {
      currentUser: async () => null,
      watchAuth: () => () => {},
      legalUrl: () => '#',
    } as unknown as PatientAccountRepository;
    render(<PatientWebPage accountRepository={accountRepository} repository={new FakePatientRepository()} />);

    expect(await screen.findByLabelText('이메일')).toBeTruthy();
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    expect(screen.getByRole('heading', { name: '내 계정' }).closest('details')).toBeNull();
    expect(screen.queryByRole('button', { name: /비회원으로 찾기/ })).toBeNull();

  });

  it('동의 조회와 저장이 완료되기 전에는 검색을 숨기고 저장 후에만 연다', async () => {
    let resolveAgreement!: (accepted: boolean) => void;
    let resolveSave: () => void = () => {};
    const pendingAgreement = new Promise<boolean>((resolve) => { resolveAgreement = resolve; });
    const agreements = vi.fn().mockReturnValueOnce(pendingAgreement).mockResolvedValue(true);
    const save = vi.fn(() => new Promise<void>((resolve) => { resolveSave = resolve; }));
    render(<PatientWebPage repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository({ hasRequiredAgreements: agreements, acceptRequiredAgreements: save })} />);
    expect(await screen.findByText('member@example.test')).toBeTruthy();
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    await act(async () => { resolveAgreement(false); });
    fireEvent.click(await screen.findByLabelText('서비스 이용약관 동의 (필수)'));
    fireEvent.click(screen.getByLabelText('개인정보 처리방침 동의 (필수)'));
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: '동의하고 계속' }));
    expect(save).toHaveBeenCalledOnce();
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    await act(async () => { resolveSave(); });
    expect(await screen.findByLabelText('처방전에서 확인한 약품명')).toBeTruthy();
    expect(agreements).toHaveBeenCalledTimes(2);
  });

  it('동의 조회 실패 시 검색을 열지 않고 재시도한다', async () => {
    const agreements = vi.fn().mockRejectedValueOnce(new Error('offline')).mockResolvedValue(true);
    render(<PatientWebPage repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository({ hasRequiredAgreements: agreements })} />);
    fireEvent.click(await screen.findByRole('button', { name: '동의 내역 다시 확인' }));
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    expect(await screen.findByLabelText('처방전에서 확인한 약품명')).toBeTruthy();
  });

  it('동의 저장 실패 시 검색을 열지 않는다', async () => {
    const save = vi.fn().mockRejectedValue(new Error('offline'));
    render(<PatientWebPage repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository({ hasRequiredAgreements: async () => false, acceptRequiredAgreements: save })} />);
    fireEvent.click(await screen.findByLabelText('서비스 이용약관 동의 (필수)'));
    fireEvent.click(screen.getByLabelText('개인정보 처리방침 동의 (필수)'));
    fireEvent.click(screen.getByRole('button', { name: '동의하고 계속' }));
    expect(await screen.findByText('동의 상태를 저장하지 못했어요. 다시 시도해 주세요.')).toBeTruthy();
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
  });

  it('로그아웃과 계정 변경 시 검색과 이전 결과를 숨기며 지연 동의 응답을 무시한다', async () => {
    let listener: (user: PatientAccount | null) => void = () => {};
    let resolveAgreement: (accepted: boolean) => void = () => {};
    const agreements = vi.fn().mockResolvedValueOnce(true).mockImplementationOnce(() => new Promise<boolean>((resolve) => { resolveAgreement = resolve; }));
    render(<PatientWebPage repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository({ watchAuth: (callback) => { listener = callback; return () => {}; }, hasRequiredAgreements: agreements })} />);
    fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), { target: { value: '타이레놀' } });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    expect(await screen.findByRole('button', { name: '선택' })).toBeTruthy();
    await act(async () => { listener({ id: 'new-user', email: 'new@example.test' }); });
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
    expect(screen.queryByRole('button', { name: '선택' })).toBeNull();
    await act(async () => { listener(null); resolveAgreement(true); });
    expect(screen.getByLabelText('이메일')).toBeTruthy();
    expect(screen.queryByLabelText('처방전에서 확인한 약품명')).toBeNull();
  });

  it('이미 로그인한 사용자는 검색 화면으로 바로 들어간다', async () => {
    const user: PatientAccount = { id: 'user-1', email: 'member@example.com' };
    const accountRepository = {
      currentUser: async () => user,
      watchAuth: () => () => {},
      legalUrl: () => '#',
      displayName: async () => '',
      hasMedicationSyncConsent: async () => false,
      hasRequiredAgreements: async () => true,
    } as unknown as PatientAccountRepository;
    render(<PatientWebPage accountRepository={accountRepository} repository={new FakePatientRepository()} />);

    expect(await screen.findByLabelText('처방전에서 확인한 약품명')).toBeTruthy();
    expect(screen.queryByRole('button', { name: /비회원으로 찾기/ })).toBeNull();
  });

  it('기존 히어로 오른쪽에 안내 두 문단과 초기 검색 결과 영역을 표시한다', async () => {
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);
    expect(await screen.findByLabelText('처방전에서 확인한 약품명')).toBeTruthy();
    expect(screen.getByText('직접 검색')).toBeTruthy();
    expect(screen.getByText('검색 결과가 여기에 표시됩니다')).toBeTruthy();
    const notice = screen.getByText('약품 검색에는 공식 의약품 데이터를 사용합니다.').parentElement!;
    expect(notice.parentElement?.className).toBe('productHeroBody');
    expect(notice.querySelectorAll('p').length).toBe(2);
    expect(notice.previousElementSibling?.tagName).toBe('H1');
    expect(screen.getByText('주변 약국은 시연용 목록이에요')).toBeTruthy();
    expect(screen.queryByRole('button', { name: /처방전으로 찾기/ })).toBeNull();
  });
  it('뒤에 추가 괄호가 있는 규격도 약 이름 아래로 분리한다', async () => {
    const medicine = {
      ...TYLENOL,
      displayName: '어린이타이레놀현탁액(아세트아미노펜)_(16g/500mL)(무색소)',
    };
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository(NEARBY, medicine)} />);

    fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), {
      target: { value: '타이레놀' },
    });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    fireEvent.click(await screen.findByRole('button', { name: '선택' }));

    expect(screen.getByRole('heading', { name: '어린이타이레놀현탁액(아세트아미노펜)' })).toBeTruthy();
    expect(screen.getByText(/16g\/500mL\(무색소\) · 정제 · 한국얀센/)).toBeTruthy();
  });

  it('선택한 약품은 사진 대신 조회정보를 전달하지 않는 식약처 링크를 제공한다', async () => {
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);
    const label = '식약처에서 의약품 정보 확인';
    expect(screen.queryByRole('link', { name: label })).toBeNull();

    fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), {
      target: { value: '타이레놀' },
    });
    fireEvent.click(screen.getByRole('button', { name: '약품 찾기' }));
    fireEvent.click(await screen.findByRole('button', { name: '선택' }));

    const link = screen.getByRole('link', { name: label });
    expect(link.getAttribute('href')).toBe('https://nedrug.mfds.go.kr/searchDrug');
    expect(link.getAttribute('target')).toBe('_blank');
    expect(link.getAttribute('rel')).toContain('noreferrer');
    expect(screen.queryByRole('img', { name: /타이레놀/ })).toBeNull();
  });

  it('약품을 고른 뒤 위치를 허용하면 주변 약국을 서버 순서 그대로 보여준다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={repository} />);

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
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    expect(await screen.findByText('180m')).toBeTruthy();
    expect(screen.getByText('1.2km')).toBeTruthy();
  });

  it('전화번호가 있는 약국만 전화 링크를 건다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    await screen.findByRole('link', { name: '02-555-1234' });
    const links = screen.getAllByRole('link');
    expect(links.map((link) => link.getAttribute('href')).filter((href) => href?.startsWith('tel:'))).toEqual(['tel:02-555-1234']);
  });

  it('참여 약국이 없으면 빈 상태를 보여준다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository([])} />);

    await searchSelectAndLocate();

    expect(await screen.findByText('이 주변엔 표시할 약국이 없어요')).toBeTruthy();
  });

  it('위치 권한이 거부되면 사유를 설명하고 재시도를 제공한다', async () => {
    stubGeolocationFailure(1);
    const repository = new FakePatientRepository();
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={repository} />);

    await searchSelectAndLocate();

    expect(await screen.findByText(/위치 권한이 거부됐어요/)).toBeTruthy();
    expect(screen.getByRole('button', { name: '다시 시도' })).toBeTruthy();
    expect(repository.listCalls).toEqual([]);
  });

  it('위치 확보 실패는 권한 거부와 다른 안내를 보여준다', async () => {
    stubGeolocationFailure(3);
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();

    expect(await screen.findByText(/위치를 가져오지 못했어요/)).toBeTruthy();
  });

  it('위치를 거부해도 지역을 골라 약국을 찾을 수 있다', async () => {
    stubGeolocationFailure(1);
    const repository = new FakePatientRepository();
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={repository} />);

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
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);

    await searchSelectAndLocate();
    fireEvent.click(await screen.findByRole('button', { name: '지역 목록 불러오기' }));
    fireEvent.change(await screen.findByLabelText('지역 선택'), {
      target: { value: '서울특별시 강남구' },
    });

    expect(await screen.findByText(/선택한 지역의 중심점에서 잰 거리/)).toBeTruthy();
  });

  it('두 글자 이상 입력하면 추천 목록을 띄우고 선택하면 바로 반영한다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={new FakePatientRepository()} />);

    fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), {
      target: { value: '타이레놀' },
    });

    const option = await screen.findByRole('option');
    fireEvent.click(within(option).getByRole('button'));

    expect(await screen.findByText('선택한 약품')).toBeTruthy();
  });

  it('한 글자만 입력하면 추천을 조회하지 않는다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={repository} />);

    fireEvent.change(await screen.findByLabelText('처방전에서 확인한 약품명'), { target: { value: '타' } });

    await new Promise((resolve) => setTimeout(resolve, 400));
    expect(repository.searchCalls).toEqual([]);
    expect(screen.queryByRole('listbox')).toBeNull();
  });

  it('한글 조합 중에는 추천을 조회하지 않는다', async () => {
    stubGeolocationSuccess(37.4979, 127.0276);
    const repository = new FakePatientRepository();
    render(<PatientWebPage accountRepository={acceptedAccountRepository()} repository={repository} />);

    const input = await screen.findByLabelText('처방전에서 확인한 약품명');
    fireEvent.compositionStart(input);
    fireEvent.change(input, { target: { value: '타이렐' } });

    await new Promise((resolve) => setTimeout(resolve, 400));
    expect(repository.searchCalls).toEqual([]);
  });
});

it('nearby home searches by region without selecting a medicine or requesting GPS', async () => {
  const repo=new FakePatientRepository();const gps=vi.fn();
  vi.stubGlobal('navigator',{geolocation:{getCurrentPosition:gps}});
  render(<PatientWebPage nearbyOnly repository={repo} accountRepository={acceptedAccountRepository()}/>);
  fireEvent.click(await screen.findByRole('button',{name:'위치 없이 지역으로 찾기'}));
  fireEvent.change(await screen.findByLabelText('지역 선택'),{target:{value:'서울특별시 강남구'}});
  await screen.findByText('역삼온누리약국');
  expect(repo.searchCalls).toEqual([]);expect(repo.listCalls).toHaveLength(1);
  expect(gps).not.toHaveBeenCalled();
});
it('nearby home keeps search unavailable before account and agreement access', async () => {
  render(<PatientWebPage nearbyOnly repository={new FakePatientRepository()} accountRepository={acceptedAccountRepository({currentUser:async()=>null})}/>);
  await screen.findByLabelText('이메일');
  expect(screen.queryByRole('button',{name:'내 위치 사용하기'})).toBeNull();
});
