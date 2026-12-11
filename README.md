# Salesforce Music Explorer

Music Explorer is a Salesforce app I built to understand how a Lightning Web Component talks to Apex and how Apex talks to an external API. You can search for a song, see its album artwork and artists, and save it to your favourites in Salesforce.

I started with one song, **Get Lucky**. First I wanted to see its name in Postman. Then I wanted to get the same name in the Salesforce debug log. Once that worked, I tried to make it appear on a card when I clicked Search. Working through the same example in all three places helped me understand which part of the app I was actually debugging.

## Following one search from the screen to Spotify

When I search for **Daft Punk**, the search component sends the text and search type to the parent LWC. The parent calls `SpotifyService.searchTracks` and passes the Apex parameter names in a JavaScript object. This is the part that connects the button on the screen to the backend:

```javascript
const page = await searchTracks({
    searchText: 'Daft Punk',
    pageNumber: 1
});

this.results = page.cards;
```

Inside Apex, `SpotifyTokenService` checks Org Cache for a valid access token. On a cache miss, it sends a POST request to Spotify’s token endpoint through the `Spotify_Accounts` Named Credential using the Client Credentials flow. Apex then sends the search request through `Spotify_API` with the bearer token. The client secret stays in Salesforce’s credential configuration.

Spotify returns track data inside `tracks.items`. I wrote `SpotifyTrack.fromSpotify()` to turn each item into a smaller object with the fields my UI uses. The left component receives those objects and renders the cards. It also turns a duration like `369626` milliseconds into `6:09`.

## A few things I learned by debugging

**A successful token request didn’t tell me whether caching worked.** My token call returned HTTP 200, but I kept seeing another callout on the next run. I checked the partition name, the value I was storing, and the expiry condition. The working partition in my org is `SpotifyCache1`. Once I fixed the cache logic, the first token lookup made one callout and the next run made zero. The song search still makes its own callout.

**Getting an image URL and displaying the image are two separate steps.** At first I looked for `images` directly on the track. The cover is actually in `album.images[0].url`, and some albums can have an empty image list. Later, I could see the correct URL in my debug output while the card still showed a broken image. That taught me to check the Apex response first and then check the browser’s image request and Salesforce Trusted URLs.

**One song can have two different IDs in the same UI.** I use the Spotify track ID to identify the song in search results and load it in the player. To remove a favourite, I need the Salesforce ID of the current user’s saved link. An early version of my removal query compared the record ID with the user ID, so it found zero rows even though I could see the favourite in Salesforce. The working query matches the link by `favouriteId` and checks `User__c` against the current user.

## How favourites work

| Salesforce object | What I use it for |
| --- | --- |
| `Favourite_Track__c` | Stores the shared song details, including its unique Spotify track ID, artwork URL and Spotify link. |
| `User_Favourite__c` | Connects a Salesforce user to a saved track. A unique key built from the user ID and Spotify track ID prevents duplicate saves for that user. |

Clicking the star sends the clicked card’s Spotify track ID to the parent. This matters because I might be listening to one song while saving another. The **My Favourites** component reads saved tracks with `@wire(getFavourites)`. After a change, I pass the stored wire result to `refreshApex()` so the UI can show the latest list.

## Playback

The bottom player uses the selected Spotify track ID. I tested Spotify’s embedded player inside Salesforce and heard the song play there. I also learned why the original preview requirement needs a fallback: the response I got for *Get Lucky* had a Spotify link and a duration, but its `previewUrl` was null. For the HTML audio preview, the intended behaviour in that case is **Preview not available** with an **Open in Spotify** link. Salesforce stores track metadata and links. The audio stays with Spotify.

## Running it in another Salesforce org

1. Create a Spotify developer app and configure its client ID and secret in Salesforce using an External Credential and Named Credential. Keep the secret out of Git.
2. Configure `Spotify_Accounts` for `https://accounts.spotify.com` and `Spotify_API` for `https://api.spotify.com`. Grant the app user access to the credential principal through a permission set.
3. Create the `SpotifyCache1` Platform Cache partition and allocate **Org Cache** capacity. The token service uses `local.SpotifyCache1.AccessToken`.
4. Deploy the custom objects, Apex classes and LWCs to your Developer org. Give the user access to the app, Apex classes, objects and fields. Add Music Explorer to the Lightning app navigation.
5. In Trusted URLs, allow `https://i.scdn.co` for images and `https://open.spotify.com` for the embedded player’s frame.

I use this small **Execute Anonymous** check before debugging the screen:

```apex
SpotifyTrackPage page = SpotifyService.searchTracks('Get Lucky', 1);
System.debug('Tracks returned: ' + page.cards.size());

if (!page.cards.isEmpty()) {
    System.debug('First track: ' + page.cards[0].trackName);
}
```

## Tests and current progress

Track search works in the LWC, including artwork, artist names, album names and duration. I’ve also verified saving favourites from a result card and tested artist and album calls separately in Apex. Search uses 10 results per request. Changing the page size to 20 produced an HTTP 400 in my app.

I’ve run all five tests in `SpotifyTokenServiceTest` using mocked responses, including token reuse, rejected credentials and malformed JSON. `SpotifyFavouriteRemovalTest` also passed. It checks that removing a favourite twice behaves correctly and that the shared track still exists afterward.

My remaining checks are the artist and album **search** flows in the LWC, Next and Previous across searches, and the complete save, view and remove flow from **My Favourites**. I’m also working through the remaining Spotify service tests before reporting a final project coverage number.