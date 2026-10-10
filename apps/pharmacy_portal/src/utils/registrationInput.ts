import type { ChangeEvent,KeyboardEvent } from 'react';
export const onlyDigits=(value:string)=>value.replace(/\D/g,'');
function group(value:string,first:number,middle:number){return value.length<=first?value:value.length<=first+middle?`${value.slice(0,first)}-${value.slice(first)}`:`${value.slice(0,first)}-${value.slice(first,first+middle)}-${value.slice(first+middle)}`;}
export function formatBusinessNumber(value:string){return group(onlyDigits(value),3,2);}
export function formatContactPhone(value:string){const v=onlyDigits(value);if(v.startsWith('02'))return group(v,2,v.length>9?4:3);return group(v,3,v.startsWith('01')||v.length>10?4:3);}
export function digitCaret(value:string,count:number){if(count===0)return 0;let seen=0;for(let i=0;i<value.length;i++){if(/\d/.test(value[i])&&++seen===count)return i+1;}return value.length;}
const revisions=new WeakMap<HTMLInputElement,number>();
function apply(input:HTMLInputElement,raw:string,caret:number,format:(s:string)=>string,update:(s:string)=>void){const formatted=format(raw),digits=onlyDigits(raw.slice(0,caret)).length;update(formatted);const gen=(revisions.get(input)??0)+1;revisions.set(input,gen);requestAnimationFrame(()=>{if(input.isConnected&&revisions.get(input)===gen&&input.value===formatted)input.setSelectionRange(digitCaret(formatted,digits),digitCaret(formatted,digits));});}
export function formattedChange(event:ChangeEvent<HTMLInputElement>,format:(s:string)=>string,update:(s:string)=>void){apply(event.currentTarget,event.currentTarget.value,event.currentTarget.selectionStart??event.currentTarget.value.length,format,update);}
export function formattedDelete(event:KeyboardEvent<HTMLInputElement>,format:(s:string)=>string,update:(s:string)=>void){const input=event.currentTarget,start=input.selectionStart??0;if(start!==input.selectionEnd)return;
 if(event.key==='Backspace'&&start>1&&input.value[start-1]==='-'){event.preventDefault();apply(input,input.value.slice(0,start-2)+input.value.slice(start),start-2,format,update);}
 else if(event.key==='Delete'&&input.value[start]==='-'&&start<input.value.length-1){event.preventDefault();apply(input,input.value.slice(0,start)+input.value.slice(start+2),start,format,update);}
}
