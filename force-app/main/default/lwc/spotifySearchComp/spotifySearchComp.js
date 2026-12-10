import { LightningElement } from 'lwc';

export default class SpotifySearchComp extends LightningElement {

    // This Block will handle search Text and track it
    searchText = '';
    handleSearchText(event){
        const searchTarget = event.target;
        this.searchText = searchTarget.value;
        searchTarget.setCustomValidity('');
        searchTarget.reportValidity();
        // alert(this.searchText);
    }   

    // This block will handle search Type Changes
    selectedType = 'track';
    trackTypeOps = [
        {label : 'Track', value : 'track'},
        {label : 'Artist', value : 'artist'},
        {label : 'Album', value : 'album'}
    ]
    handleTypeChange(event){
        this.selectedType = event.detail.value;
    }

    // This Function will responsible for getting user search text and give it to the parent Comp or Apex Classes.
    handleSearch(){
        const input = this.template.querySelector('.searchTxt');
        const txt = this.searchText.trim();
        input.setCustomValidity(txt ? '' : 'Enter a song, artist, or album');
        input.reportValidity();
        if(!txt){
            return;
        }

        // alert(`Search Text: ${this.searchText}, Selected Type: ${this.selectedType}`);
        // Here we are dispatch the search details to the parent Comp on musicSearch Event.
        this.dispatchEvent(
            new CustomEvent('musicsearch', {
                detail : 
                {'searchText' : this.searchText, 'searchType' : this.selectedType}
            })
        );

    }

}