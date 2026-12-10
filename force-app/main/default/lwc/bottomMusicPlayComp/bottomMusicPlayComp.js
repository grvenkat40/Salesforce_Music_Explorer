import { LightningElement, api } from 'lwc';

export default class BottomMusicPlayComp extends LightningElement {
    @api track;
    get embedUrl(){
        const trackId = this.track?.spotifyTrackId;
        return trackId
            ? `https://open.spotify.com/embed/track/${encodeURIComponent(trackId)}`
            : null;
    }
}