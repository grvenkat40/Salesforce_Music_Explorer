import { LightningElement, api } from 'lwc';

export default class BottomMusicPlayComp extends LightningElement {
    //This public property is used for getting the track id from the Music Explorer
    @api track;

    //This is used to get the track Id from the Favourite page.
    @api selectedTrackId;

    get embedUrl(){
        const trackId = this.track?.spotifyTrackId ?? this.selectedTrackId;
        return trackId
            ? `https://open.spotify.com/embed/track/${encodeURIComponent(trackId)}`
            : null;
    }
}