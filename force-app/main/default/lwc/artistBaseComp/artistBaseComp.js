import { LightningElement, api, wire } from 'lwc';
import getArtistDetails from '@salesforce/apex/SpotifyService.getArtistDetails'; 

export default class ArtistBaseComp extends LightningElement {
    @api artistId;

    @wire(getArtistDetails, {artistId : '$artistId'})wiredArtist;


}