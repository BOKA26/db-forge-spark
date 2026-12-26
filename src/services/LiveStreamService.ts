/**
 * Vidéo en direct pour la démonstration : la caméra du vendeur est vue dans un autre onglet du même navigateur
 * (WebRTC entre les deux onglets, sans serveur vidéo). Sans caméra, une image animée la remplace.
 */
type Role = "publisher" | "subscriber";
type Signal = { de: string; a?: string; type: "demande" | "offre" | "reponse" | "glace" | "fin"; contenu?: any };

const imageAnimee = () => {
  const c = document.createElement("canvas");
  c.width = 1280;
  c.height = 720;
  const g = c.getContext("2d")!;
  const tracer = () => {
    const t = Date.now() / 1000;
    g.fillStyle = "#2b1a12";
    g.fillRect(0, 0, 1280, 720);
    g.fillStyle = "#ee6a2c";
    g.beginPath();
    g.arc(640 + Math.sin(t) * 260, 300, 90, 0, 7);
    g.fill();
    g.fillStyle = "#fff";
    g.font = "700 54px system-ui, sans-serif";
    g.textAlign = "center";
    g.fillText("Direct de démonstration", 640, 540);
    g.font = "36px system-ui, sans-serif";
    g.fillText(new Date().toLocaleTimeString("fr-FR"), 640, 600);
  };
  tracer();
  const boucle = setInterval(tracer, 100);
  const flux = c.captureStream(10);
  flux.getVideoTracks()[0].addEventListener("ended", () => clearInterval(boucle));
  return { flux, arreter: () => clearInterval(boucle) };
};

export class LiveStreamService {
  private moi = crypto.randomUUID();
  private canal: BroadcastChannel | null = null;
  private liens = new Map<string, RTCPeerConnection>();
  private flux: MediaStream | null = null;
  private arreterImage: (() => void) | null = null;
  private surFlux: ((f: MediaStream) => void) | null = null;
  private role: Role = "subscriber";

  initialize(role: Role, nom: string) {
    this.canal?.close();
    this.role = role;
    this.canal = new BroadcastChannel(`bokatrade-${nom}`);
    this.canal.onmessage = (e) => this.recevoir(e.data as Signal);
  }

  /** Vendeur : ouvre la caméra (ou l'image animée) et l'affiche dans la zone donnée. */
  async startBroadcast(zone: HTMLElement) {
    if (!this.flux) {
      try {
        this.flux = await navigator.mediaDevices.getUserMedia({ video: true, audio: true });
      } catch {
        const image = imageAnimee();
        this.flux = image.flux;
        this.arreterImage = image.arreter;
      }
    }
    this.montrer(zone, this.flux, true);
  }

  /** Spectateur : demande la vidéo au vendeur. */
  watch(zone: HTMLElement, pret: () => void) {
    this.surFlux = (f) => {
      this.montrer(zone, f, false);
      pret();
    };
    this.envoyer({ type: "demande" });
  }

  toggleCamera(actif: boolean) {
    this.flux?.getVideoTracks().forEach((p) => (p.enabled = actif));
  }

  toggleMicrophone(actif: boolean) {
    this.flux?.getAudioTracks().forEach((p) => (p.enabled = actif));
  }

  leaveChannel() {
    if (this.canal && this.role === "publisher") this.envoyer({ type: "fin" });
    this.liens.forEach((l) => l.close());
    this.liens.clear();
    this.arreterImage?.();
    this.flux?.getTracks().forEach((p) => p.stop());
    this.flux = this.arreterImage = this.surFlux = null;
    this.canal?.close();
    this.canal = null;
  }

  private montrer(zone: HTMLElement, flux: MediaStream, muet: boolean) {
    const v = document.createElement("video");
    Object.assign(v, { autoplay: true, playsInline: true, muted: true, controls: !muet, srcObject: flux });
    v.className = "w-full h-full object-cover";
    zone.replaceChildren(v);
    v.play().catch(() => undefined);
  }

  private envoyer(s: Omit<Signal, "de">) {
    this.canal?.postMessage({ ...s, de: this.moi });
  }

  private lien(autre: string) {
    const l = new RTCPeerConnection();
    l.onicecandidate = (e) => e.candidate && this.envoyer({ type: "glace", a: autre, contenu: e.candidate.toJSON() });
    l.ontrack = (e) => this.surFlux?.(e.streams[0]);
    this.liens.set(autre, l);
    return l;
  }

  private async recevoir(s: Signal) {
    if (s.a && s.a !== this.moi) return;
    if (s.type === "demande" && this.role === "publisher" && this.flux) {
      const l = this.lien(s.de);
      this.flux.getTracks().forEach((p) => l.addTrack(p, this.flux!));
      await l.setLocalDescription(await l.createOffer());
      this.envoyer({ type: "offre", a: s.de, contenu: l.localDescription!.toJSON() });
    } else if (s.type === "offre" && this.role === "subscriber") {
      const l = this.lien(s.de);
      await l.setRemoteDescription(s.contenu);
      await l.setLocalDescription(await l.createAnswer());
      this.envoyer({ type: "reponse", a: s.de, contenu: l.localDescription!.toJSON() });
    } else if (s.type === "reponse") await this.liens.get(s.de)?.setRemoteDescription(s.contenu);
    else if (s.type === "glace") await this.liens.get(s.de)?.addIceCandidate(s.contenu).catch(() => undefined);
  }
}
