// Stands where the village server (server/) stood, under the same name, and only says that it is closed.
import { DurableObject } from 'cloudflare:workers';
import { closed } from '../closed.js';

const worker = { fetch: closed };
export default worker;

/** Cloudflare asks that the class stay as long as its object is there. It does nothing: what the old object
 *  had kept lies untouched until the owner deletes the Worker, and an alarm left over ends here. */
export class Village extends DurableObject {
  fetch(req) { return closed(req); }
  webSocketMessage(ws) { ws.close(1001, 'closed'); }
  alarm() {}
}
