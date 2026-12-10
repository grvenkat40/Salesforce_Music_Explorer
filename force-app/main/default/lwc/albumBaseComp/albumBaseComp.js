import { LightningElement, api, wire } from 'lwc';
import getAlbumDetails from '@salesforce/apex/SpotifyService.getAlbumDetails';

export default class AlbumBaseComp extends LightningElement {
    @api albumId;

    @wire(getAlbumDetails, {albumId : '$albumId', trackOffset : 0})wiredAlbum;

}