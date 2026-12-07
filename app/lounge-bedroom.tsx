'use client';
// '내 방': one room system. The 3D room is walked in and decorated directly
// (꾸미기 모드); there is no separate 2D decorating canvas any more. Friends
// who walk in appear live, and the room has its own chat and stickers.
import { useMemo, useState, type ReactNode } from 'react';
import { MessageCircle } from './ui/icons';
import type { LoungeSave } from './lounge-look';
import type { RoomAccess } from './lounge-bedroom-data';
import type { CloudRoom, CloudRoomView } from './lounge-cloud-room';
import { Bedroom3D, type RoomPresence } from './lounge-bedroom-3d';
import { OwnerGuestbook } from './lounge/FriendVisit';
import { preloadRoomAssets } from './lounge-bedroom-scene';
import { defaultBedroom } from './lounge-bedroom-data';
import { maskFurnitureSave } from './lounge-furniture-protection';
import { AquaPanel, TakuModal } from './lounge/Aquarium';
import { aquaPlacedSlots } from './lounge-fish-aqua-ui';
import type { TakuView } from './lounge-fish-aqua';

/** Called when I walk up to my door: the room's models start loading. */
export function preloadBedroom(save: LoungeSave) {
  preloadRoomAssets(save.bedroom ?? defaultBedroom(save.actor));
}


export function BedroomEditor(props: {
  save: LoungeSave;
  onChange: (save: LoungeSave) => void;
  notice: (message: string) => void;
  unlocks?: readonly string[];
  presence?: RoomPresence;
  onDecorated?: () => void;
  onAccess?: (access: RoomAccess) => void;
  room?: CloudRoom;
  view?: CloudRoomView;
  onChat?: () => void;
  stickers?: ReactNode;
  onExit?: () => void;
  onDress?: () => void;
  onCook?: () => void;
  /** 시간 체계 P1: 하루 마감 at my bed. */
  onSleep?: () => void;
  onNpcTalk?: () => void;
  spawn?: 'door' | 'bed';
  onNearDoor?: () => void;
}) {
  const owned = props.view?.life?.me.furniture, strict = props.view?.life?.me.furnitureStrict;
  const roomActor = props.save.actor;
  const policy = useMemo(() => ({ owned, strict, roomActor }), [owned, strict, roomActor]);
  const save = useMemo(() => maskFurnitureSave(props.save, policy), [props.save, policy]);
  // The room grows with 집 확장 (범마을 부동산).
  const house = props.view?.life?.me.house ?? 0;
  // 보여 주는 수집 (FX4): my aquarium list and the 어탁 card.
  const aqua = props.view?.life?.aqua;
  const [aquaOpen, setAquaOpen] = useState(false);
  const [taku, setTaku] = useState<TakuView | null>(null);
  return (
    <div className="b3-bedroom-experience">
      <Bedroom3D
        key={`${props.save.actor}-${house}`}
        house={house}
        save={save}
        onChange={(next) => props.onChange(maskFurnitureSave(next, policy))}
        notice={props.notice}
        unlocks={props.unlocks}
        presence={props.presence}
        onDecorated={props.onDecorated}
        onAccess={props.onAccess}
        onExit={props.onExit}
        onDress={props.onDress}
        onCook={props.onCook}
        onSleep={props.onSleep}
        guest={props.view?.life?.npcGuests?.[String(props.save.actor)]}
        clockOffset={props.view?.clockOffset}
        onNpcTalk={props.onNpcTalk}
        spawn={props.spawn}
        onNearDoor={props.onNearDoor}
        aqua={aqua?.me}
        onAquarium={() => setAquaOpen(true)}
        onTaku={setTaku}
      />
      {aquaOpen && (
        <AquaPanel
          aqua={aqua}
          own
          room={props.room}
          notify={props.notice}
          onClose={() => setAquaOpen(false)}
          placedSlots={aquaPlacedSlots((props.save.bedroom ?? defaultBedroom(props.save.actor)).items)}
        />
      )}
      {taku && <TakuModal t={taku} onClose={() => setTaku(null)} />}
      {(props.onChat || props.stickers || (props.room && props.view)) && (
        <div className="b3-owner-bar">
          {props.onChat && (
            <button type="button" className="b3-chat-button" onClick={props.onChat} data-testid="room-chat">
              <MessageCircle size={17} /> 이 방 수다
            </button>
          )}
          {props.stickers}
          {props.room && props.view && <OwnerGuestbook room={props.room} view={props.view} />}
        </div>
      )}
    </div>
  );
}
