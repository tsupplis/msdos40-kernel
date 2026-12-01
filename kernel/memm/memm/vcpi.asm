	title VCPI - protected-mode services for DOS extenders
; VCPI 1.0 (June 1989), sections 4 and 5. There are two entry points:
;   vcpi_vm: INT 67h/DEh from the DOS VM, through EMM_pEntry in emm.asm.
;   vcpi_pm: far call from a protected-mode client using its own GDT and CR3.
; DE01h links them: it gives the client mappings for the resident low-memory
; code/data plus three GDT slots. Neither entry acquires another XMS block.
	.386p
	include vdmseg.inc
	include vdmsel.inc
	include vm386.inc
	include instr386.inc
	include desc.inc
	include emmdef.inc
	include page.inc
	include emm386.inc

; DE0Ch input in the common first MiB. GDTR and IDTR are *pointers* to
; six-byte pseudo-descriptors; CR3 is a physical address, not a pointer.
VcSwitch struc
	client_cr3	dd ?
	client_gdtr	dd ?
	client_idtr	dd ?
	client_ldt	dw ?
	client_task	dw ?
	client_entry	df ?		; 32-bit IP followed by 16-bit CS
VcSwitch ends

LOW_PAGES	equ 100000h / P_SIZE
QUARTERS	equ EMS_PAGE_BYTES / P_SIZE
QUARTER_MASK	equ (1 shl QUARTERS)-1
TSS_BUSY_BIT	equ 2
VM_RETURN_FLAGS	equ 20000h or SYS_IOPL or 2	; VM, IOPL=3, IF=0
BIOS_MASTER	equ 08h
BIOS_SLAVE	equ 70h

_DATA segment
	public vcpi_enabled
vcpi_enabled	db 1
; Single DOS VM: DE0Ch saves these before relinquishing control; the
; return entry must not rely on the client to preserve any host table.
host_gdt	df ?
host_idt	df ?
host_cr3	dd ?
master_base	dw BIOS_MASTER
slave_base	dw BIOS_SLAVE
old_master	dq 8 dup (0)
old_slave	dq 8 dup (0)
	extrn _pft386:word, _emm_free:word, _total_pages:word
	extrn _free_top:word, _free_count:word
	extrn dma_phys_lo:dword, dma_phys_end:dword
_DATA ends

_TEXT segment
	assume cs:_TEXT, ds:DGROUP, es:nothing, ss:nothing
	public vcpi_vm
	extrn hw_int:near

; V86 dispatcher. BP+VTFO addresses VM_TRAP_FRAME on the ring-0 stack;
; DS and ES already address DGROUP, not the caller's real-mode segments.
; Exit via IRETD with AH=status and only the function's outputs changed.
; DE0Ch transfers control instead of returning through the interrupt frame.
vcpi_vm proc near
	cmp	[vcpi_enabled],0
	je	vc_absent
	test	al,al
	jz	vc_version
	cmp	al,1
	je	vc_interface
	cmp	al,5
	jbe	vc_memory
	cmp	al,6
	je	vc_translate
	cmp	al,7
	je	vc_cr0
	cmp	al,9
	jbe	vc_debug
	cmp	al,0ah
	je	vc_picget
	cmp	al,0bh
	je	vc_picset
	cmp	al,0ch
	je	vc_enter
	jmp	short vc_unknown
vc_absent:
	mov	ah,INVALID_FUNCTION
	jmp	short vc_iret
vc_unknown:
	mov	ah,INVALID_SUBFUNCTION
	jmp	short vc_iret
vc_version:
	mov	bx,0100h
	jmp	short vc_ok
vc_memory:
	call	page_service
	jmp	short vc_iret
vc_cr0:
	mov	ebx,cr0
	jmp	short vc_ok
vc_picget:
	mov	bx,[master_base]
	mov	cx,[slave_base]
vc_ok:
	xor	ah,ah
vc_iret:
	pop	ebp
	iretd
; DE06h: CX is a low-memory page number, EDX the physical byte address.
; Read the live PTE, not CX shifted left: a LIM window or UMB can be remapped.
vc_translate:
	cmp	cx,LOW_PAGES
	jae	vc_badpage
	push	bx
	mov	bx,PAGET_GSEL
	mov	es,bx
	mov	bx,cx
	shl	bx,2
	mov	edx,es:[bx]
	pop	bx
	test	dl,P_PRES
	jz	vc_badpage
	and	edx,0fffff000h
	jmp	vc_ok
vc_badpage:
	mov	ah,PHYS_PAGE_RANGE
	jmp	vc_iret

; DE01h: V86 ES:DI -> client's first page table, DS:SI -> three GDT slots.
; Return DI just past the shared PTEs and EBX = far-call offset in slot 0.
; Copy only the first MiB: later entries remain the client's to populate.
vc_interface:
	push	eax
	push	esi
	push	edi
	push	cx
	cld
	mov	ax,FLAT_GSEL
	mov	es,ax
	movzx	ebx,[bp.VTFO+VMTF_ES]
	shl	ebx,4
	movzx	edi,di
	add	edi,ebx
	movzx	ebx,[bp.VTFO+VMTF_DS]
	shl	ebx,4
	movzx	esi,si
	add	ebx,esi
	mov	ax,PAGET_GSEL
	mov	ds,ax
	xor	si,si
	mov	cx,LOW_PAGES
vc_pte:
	lodsd
	and	eax,not 0e00h		; VCPI requires PTE software bits 9..11 clear
	mov	es:[edi],eax
	add	edi,4
	loop	vc_pte
	mov	ax,GDTD_GSEL
	mov	ds,ax
	mov	si,VDMC_GSEL
	mov	edi,ebx
	mov	cx,2 * (size desc / 4)	; slot 0 = USE16 code, slot 1 = DGROUP
vc_desc:
	lodsd
	mov	es:[edi],eax
	add	edi,4
	loop	vc_desc
	mov	eax,ds:[FLAT_GSEL]	; slot 2 = flat data for linear addresses
	mov	es:[edi],eax
	mov	eax,ds:[FLAT_GSEL+4]
	mov	es:[edi+4],eax
	pop	cx
	pop	edi
	add	di,LOW_PAGES * 4
	pop	esi
	pop	eax
	mov	ebx,offset _TEXT:vcpi_pm
	jmp	vc_ok

; DE08h/09h: read/write DR0..3, DR6, DR7 at V86 ES:DI. Leave the DR4
; and DR5 positions untouched; they are holes, not additional registers.
vc_debug:
	push	edi
	push	ebx
	mov	bx,FLAT_GSEL
	mov	es,bx
	movzx	ebx,[bp.VTFO+VMTF_ES]
	shl	ebx,4
	movzx	edi,di
	add	edi,ebx
	cmp	al,8
	jne	vc_dr_write
	irp n,<0,1,2,3,6,7>
	mov	ebx,dr&n
	mov	es:[edi+4*n],ebx
	endm
	jmp	short vc_dr_done
vc_dr_write:
	irp n,<0,1,2,3,6>
	mov	ebx,es:[edi+4*n]
	mov	dr&n,ebx
	endm
	mov	ebx,es:[edi+4*7]
	and	bh,not 20h		; same DR7.GD policy as FltrGDbit in vminst.asm
	mov	dr7,ebx
vc_dr_done:
	pop	ebx
	pop	edi
	jmp	vc_ok

; DE0Ch, V86 -> protected (section 4.6). ESI is a linear VcSwitch address.
; Interrupts stay off. Switch CR3 before dereferencing the client GDT:
; unlike the switch block, that GDT may be outside the shared first MiB.
; After LGDT, do not reload any segment before the far jump. The client
; inherits the cached host SS and must install its own stack before STI.
vc_enter:
	mov	eax,cr3
	mov	[host_cr3],eax
	OP32				; 32-bit table bases even in USE16 code
	sgdt	[host_gdt]
	OP32
	sidt	[host_idt]
	mov	ax,FLAT_GSEL
	mov	ds,ax
	push	ebx
	mov	eax,[esi.client_cr3]
	mov	cr3,eax
	mov	ebx,[esi.client_gdtr]
	OP32
	lgdt	fword ptr [ebx]
	mov	ebx,[ebx+2]		; linear base following the GDT limit
	movzx	eax,[esi.client_task]
	and	ax,SELECTOR_MASK
	and	[ebx+eax].RIGHTS,not TSS_BUSY_BIT	; LTR needs an available TSS
	mov	ebx,[esi.client_idtr]
	OP32
	lidt	fword ptr [ebx]
	lldt	[esi.client_ldt]
	ltr	ax
	pop	ebx
	pop	ebp
	jmp	[esi.client_entry]
vcpi_vm endp

; Protected-mode API (section 5): DE03h..05h use the same allocator as
; INT 67h; DE0Ch returns to V86. Our selector numbers belong to the client:
; CS+8, not the host's VDMD_GSEL, selects the data descriptor from DE01h.
; Preserve client segments. Although our code is USE16 the client's far
; return address is two DWORDs, so the ordinary return must be operand-size 32.
vcpi_pm proc far
	push	ds
	push	ax
	mov	ax,cs
	add	ax,size desc
	mov	ds,ax
	pop	ax
	cmp	ax,0de0ch
	je	vc_return
	pushf
	cli
	cmp	ax,0de03h
	jb	vc_pm_bad
	cmp	ax,0de05h
	ja	vc_pm_bad
	call	page_service
	jmp	short vc_pm_done
vc_pm_bad:
	mov	ah,INVALID_SUBFUNCTION
vc_pm_done:
	popf
	pop	ds
	OP32
	retf
; DE0Ch, protected -> V86 (section 5.2). The caller's low-memory stack is
; shared under both CR3s. Past our saved DS and its far return address is
; a 386 IRET frame: EIP, CS, flags, ESP, SS, ES, DS, FS, GS (all DWORDs).
; The flags slot is reserved for us: do not inherit client VM, IF or IOPL.
vc_return:
	cli
	add	esp,10			; saved DS and the client's 32-bit far return
	mov	eax,[host_cr3]
	mov	cr3,eax
	OP32
	lgdt	[host_gdt]
	OP32
	lidt	[host_idt]
	mov	ax,GDTD_GSEL
	mov	ds,ax
	and	ds:[TSS_GSEL].RIGHTS,not TSS_BUSY_BIT
	mov	ax,TSS_GSEL
	ltr	ax
	xor	ax,ax
	lldt	ax
	mov	dword ptr ss:[esp.VMTF_EFLAGS],VM_RETURN_FLAGS
	iretd
vcpi_pm endp

; DE02h returns highest allocatable address; DE03h counts free 4 KiB pages;
; DE04h returns one physical address; DE05h releases the address in EDX.
; Both callers provide DS=DGROUP and IF=0 throughout the ownership update.
;
; _emm_free contains indices of whole 16 KiB frames available to LIM.
; A first allocation removes one such frame; its _pft386 address is aligned
; so the low four bits are available as a live-subpage mask. While any bit
; is set, LIM cannot acquire that frame. Clearing the last bit restores its
; original address and puts its index back. UMB backing is outside this table.
page_service proc near
	push	ebx
	push	ecx
	push	esi
	push	edi
	mov	si,[_pft386]
	mov	cx,[_total_pages]
	cmp	al,5
	je	pg_release
	xor	edx,edx
	cmp	al,2
	je	pg_high
pg_partial:				; use spare quarters before taking another frame
	test	byte ptr [si],QUARTER_MASK
	jz	pg_next
	xor	bx,bx
pg_bit:
	bt	[si],bx
	jc	pg_used
	cmp	al,4
	je	pg_take
	inc	edx
pg_used:
	inc	bx
	cmp	bx,QUARTERS
	jb	pg_bit
pg_next:
	add	si,4
	loop	pg_partial
	mov	di,[_free_top]
	shl	di,1
	add	di,[_emm_free]
	mov	cx,[_free_count]
	jcxz	pg_end
pg_free:				; _emm_free also contains conventional LIM frames
	mov	bx,[di]
	shl	bx,2
	mov	si,[_pft386]
	add	si,bx
	mov	ebx,[si]
	call	vc_frame_eligible
	jc	pg_skip
	cmp	al,4
	je	pg_reserve
	add	edx,QUARTERS
pg_skip:
	add	di,2
	loop	pg_free
pg_end:
	cmp	al,3
	je	pg_ok
	mov	ah,NOT_ENOUGH_FREE_MEM
	jmp	pg_exit
pg_reserve:				; fill the selected slot with the old stack top
	mov	bx,[_free_top]
	shl	bx,1
	add	bx,[_emm_free]
	push	word ptr [bx]
	pop	word ptr [di]
	inc	[_free_top]
	dec	[_free_count]
	xor	bx,bx
pg_take:
	mov	edx,[si]
	and	dx,0f000h
	bts	word ptr [si],bx
	shl	bx,12
	add	dx,bx
	jmp	short pg_ok
pg_high:
	mov	ebx,[si]
	and	bx,0f000h
	call	vc_frame_eligible
	jc	pg_hnext
	add	ebx,EMS_PAGE_BYTES-P_SIZE
	cmp	edx,ebx
	jae	pg_hnext
	mov	edx,ebx
pg_hnext:
	add	si,4
	loop	pg_high
	jmp	short pg_ok
pg_release:
	mov	edi,edx
	and	edi,not (EMS_PAGE_BYTES-1)	; enclosing aligned LIM frame
pg_find:
	mov	ebx,[si]
	and	bl,not QUARTER_MASK
	cmp	ebx,edi
	je	pg_found
	add	si,4
	loop	pg_find
pg_invalid:
	mov	ah,LOG_PAGE_RANGE
	jmp	short pg_exit
pg_found:
	mov	bx,dx			; physical bits 13:12 select the quarter
	shr	bx,12
	and	bx,QUARTERS-1
	btr	word ptr [si],bx
	jnc	pg_invalid
	test	byte ptr [si],QUARTER_MASK
	jnz	pg_ok
	sub	si,[_pft386]
	shr	si,2
	dec	[_free_top]
	inc	[_free_count]
	mov	bx,[_free_top]
	shl	bx,1
	add	bx,[_emm_free]
	mov	[bx],si
pg_ok:
	xor	ah,ah
pg_exit:
	pop	edi
	pop	esi
	pop	ecx
	pop	ebx
	ret
page_service endp

; CF clear if the physical frame in EBX can be pinned until DE05h.
; DMA may exchange the contents of its bank even while LIM is otherwise idle.
vc_frame_eligible proc near
	cmp	ebx,ABOVE_HMA
	jb	vc_frame_end
	cmp	ebx,[dma_phys_lo]
	jb	vc_frame_ok
	cmp	ebx,[dma_phys_end]
	ret
vc_frame_ok:
	clc
vc_frame_end:
	ret
vc_frame_eligible endp

; DE0Bh: BX/CX are the vector bases the client has programmed into its
; master/slave PICs. We change only the monitor IDT, never the PICs. The
; V86 interrupt gate in emm.asm intercepts this notification with IF clear.
; Reject overlapping banks, CPU exception vectors (except the BIOS master)
; and the INT 67h bank: none can safely be replaced by our IRQ gates.
vc_picset:
	cmp	bx,[master_base]
	jne	vc_change
	cmp	cx,[slave_base]
	je	vc_ok
vc_change:
	cmp	bx,BIOS_MASTER
	je	vc_bases
	cmp	bx,20h
	jb	vc_badpic
vc_bases:
	cmp	cx,20h
	jb	vc_badpic
	cmp	bx,cx
	je	vc_badpic
	cmp	bx,60h			; cannot displace the INT 67h gate
	je	vc_badpic
	cmp	cx,60h
	je	vc_badpic
	test	bx,0ff07h
	jnz	vc_badpic
	test	cx,0ff07h
	jnz	vc_badpic
	pushad
	mov	ax,IDTD_GSEL
	mov	es,ax
	; Undo both old banks first: the new master may use the old slave bank.
	mov	si,offset DGROUP:old_master
	mov	di,[master_base]
	cmp	di,BIOS_MASTER
	je	vc_oldslave
	call	restore_gates
vc_oldslave:
	mov	si,offset DGROUP:old_slave
	mov	di,[slave_base]
	cmp	di,BIOS_SLAVE
	je	vc_newmaster
	call	restore_gates
vc_newmaster:
	mov	[master_base],bx
	mov	[slave_base],cx
	mov	di,bx
	mov	si,offset DGROUP:old_master
	mov	bx,offset _TEXT:irq_stubs
	cmp	di,BIOS_MASTER
	je	vc_newslave
	call	install_gates
vc_newslave:
	mov	di,[slave_base]
	mov	si,offset DGROUP:old_slave
	mov	bx,offset _TEXT:irq_slave
	cmp	di,BIOS_SLAVE
	je	vc_irq_done
	call	install_gates
vc_irq_done:
	popad
	jmp	vc_ok
vc_badpic:
	mov	ah,PHYS_PAGE_RANGE
	jmp	vc_iret
; Both helpers take ES=IDT alias, DI=vector base, DS:SI=eight saved gates.
; install_gates also takes BX=first per-IRQ stub. BIOS gates stay in place
; so the original handlers can still distinguish IRQs from CPU exceptions.
restore_gates proc near
	shl	di,3
	mov	cx,16
	cld
	rep	movsd
	ret
restore_gates endp
install_gates proc near
	shl	di,3
	mov	cx,8
vc_gate:
	mov	eax,es:[di]
	mov	[si],eax
	mov	eax,es:[di+4]
	mov	[si+4],eax
	mov	es:[di],bx
	mov	word ptr es:[di+2],VDMC_GSEL
	mov	dword ptr es:[di+4],D_386INT0 shl 8
	add	bx,irq_stride
	add	di,8
	add	si,8
	loop	vc_gate
	ret
install_gates endp

; Match vmtrap.asm's hw_int contract: saved EBP, BP at the VM trap frame,
; then one word containing the vector to reflect into the DOS IVT. Keep
; every stub the same length; install_gates steps between them by irq_stride.
irq_stub macro base,line
	push	ebp
	mov	bp,sp
	push	VDMD_GSEL
	pop	ds
	push	word ptr [base]
	add	word ptr [bp-2],line
	jmp	near ptr hw_int
endm
irq_stubs:
	irq_stub master_base,0
irq_stride equ $-irq_stubs
	irp i,<1,2,3,4,5,6,7>
	irq_stub master_base,i
	endm
irq_slave:
	irp i,<0,1,2,3,4,5,6,7>
	irq_stub slave_base,i
	endm
_TEXT ends
	end
