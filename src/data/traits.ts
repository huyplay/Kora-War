import type { Origin, Role } from './types';
export const ORIGINS: Record<Origin, {
    name: string;
    icon: string;
    color: string;
    effect: string;
}> = {
    dawn: { name: 'Bình Minh', icon: '☀', color: '#efc776', effect: 'Mốc 2/4/6: toàn đội nhận 40/90/160 lá chắn xuất trận (cổ điển: 55).' },
    grove: { name: 'Lâm Linh', icon: '❧', color: '#7be6b0', effect: 'Mốc 2/4/6: toàn đội hồi 3/7/12 HP/giây (cổ điển: 4).' },
    void: { name: 'Hư Không', icon: '◈', color: '#bf99f4', effect: 'Mốc 2/4/6: toàn đội tăng 10%/22%/40% sát thương (cổ điển: 15%).' },
    frost: { name: 'Băng Thệ', icon: '❄', color: '#8fd9ed', effect: 'Mốc 2/4/6: đòn đánh làm chậm 15%/25%/40% (cổ điển: 20%).' },
    storm: { name: 'Lôi Đình', icon: 'ϟ', color: '#e6d47a', effect: 'Mốc 2/4/6: hồi mana nhanh hơn 12%/25%/40% (cổ điển: 20%).' },
};
export const ROLES: Record<Role, {
    name: string;
    icon: string;
    effect: string;
}> = {
    vanguard: { name: 'Tiên Phong', icon: '⚔', effect: 'Mốc 2/4/6: Tiên Phong tăng 15%/30%/50% tốc đánh (cổ điển: 20%).' },
    ranger: { name: 'Du Hiệp', icon: '➶', effect: 'Mốc 2/4/6: Du Hiệp tăng 15%/30%/50% sát thương (cổ điển: 20%).' },
    mage: { name: 'Thuật Sư', icon: '✦', effect: 'Mốc 2/4/6: Thuật Sư giảm 15%/28%/40% hồi chiêu (cổ điển: 25%).' },
    guardian: { name: 'Hộ Vệ', icon: '⬡', effect: 'Mốc 2/4/6: Hộ Vệ tăng 20%/40%/70% máu tối đa (cổ điển: 25%).' },
    support: { name: 'Dẫn Linh', icon: '✧', effect: 'Mốc 2/4/6: Dẫn Linh giảm 15%/28%/40% hồi chiêu (cổ điển: 25%).' },
};
