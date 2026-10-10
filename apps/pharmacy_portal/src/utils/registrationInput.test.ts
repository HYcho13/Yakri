import {it,expect} from 'vitest';
import {formatBusinessNumber,formatContactPhone,digitCaret} from './registrationInput';
it('formats complete and partial business numbers while preserving digits',()=>{expect(formatBusinessNumber('1234567890')).toBe('123-45-67890');expect(formatBusinessNumber('1234')).toBe('123-4');expect(formatBusinessNumber('123-45-67890')).toBe('123-45-67890');});
it('formats mobile and landline contacts',()=>{expect(formatContactPhone('01012345678')).toBe('010-1234-5678');expect(formatContactPhone('0212345678')).toBe('02-1234-5678');expect(formatContactPhone('0311234567')).toBe('031-123-4567');expect(formatContactPhone('0101234')).toBe('010-1234');});
it('keeps cursor at the same digit on middle edits',()=>{expect(digitCaret('123-45-67890',4)).toBe(5);expect(digitCaret('010-1234-5678',0)).toBe(0);});
