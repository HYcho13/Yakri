// @vitest-environment jsdom
import React from 'react';
import {afterEach,it,expect} from 'vitest';
import {render,screen,fireEvent,waitFor,cleanup} from '@testing-library/react';
import {PharmacyPortalPage} from './PharmacyPortalPage';
const row={id:'audit-only',status:'open',distanceMeters:100,createdAt:new Date().toISOString(),expiresAt:'2099-01-01T00:00:00Z',items:[{id:1,displayName:'AUDIT_OLD_ACCOUNT_ITEM'}],respondedAt:null,responseExpiresAt:null};
afterEach(cleanup);
it('old portal clears inquiry details when server authorization rejects refresh',async()=>{
 let revoked=false;
 const repo={currentUserEmail:async()=> 'audit@example.invalid',fetchMemberships:async()=>[{pharmacyId:'audit-pharmacy',pharmacyName:'Audit Pharmacy',role:'owner'}],fetchInquiries:async()=>{if(revoked)throw new Error('AUDIT_AUTH_DENIED');return[row];},watchResponses:()=>()=>{},fetchPendingClaimRequest:async()=>null};
 render(<PharmacyPortalPage repository={repo as any}/>);
 await screen.findByText('Audit Pharmacy');expect(screen.getAllByText('AUDIT_OLD_ACCOUNT_ITEM').length).toBeGreaterThan(0);
 revoked=true;fireEvent.click(screen.getByRole('button',{name:'새로고침'}));await screen.findByText('AUDIT_AUTH_DENIED');
 expect(screen.queryAllByText('AUDIT_OLD_ACCOUNT_ITEM')).toHaveLength(0);
});
import {PharmacistApplicationPanel} from '../features/pharmacy/PharmacistApplicationPanel';
import {formatBusinessNumber} from '../utils/registrationInput';
it('business number maxlength must allow the 12-character formatted 10-digit number',()=>{
 render(<PharmacistApplicationPanel repo={{} as any} email="audit@example.invalid" onSubmitted={async()=>{}}/>);
 const input=screen.getByLabelText('사업자등록번호') as HTMLInputElement;
 expect(input.maxLength).toBeGreaterThanOrEqual(formatBusinessNumber('1234567890').length);
});
