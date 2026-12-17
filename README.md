# Salesforce Music Explorer

Music Explorer is a Salesforce app I built to understand how Lightning Web Components, Apex, and an external API work together. A user can search Spotify for tracks, artists, and albums, open their details, play music through an embedded Spotify player when available, and save favourite tracks inside Salesforce.

I started this project with one small goal: search for **Get Lucky** from Execute Anonymous and get the track name back. Once that worked, I used the same Apex service to display the results as cards in an LWC. Building it in that order helped me debug each part separately. When an album cover was missing, for example, I could check the Spotify response, then the Apex wrapper, and finally the value the component received.

## Quick Video cap for your Understanding.
https://drive.google.com/file/d/1v3jhyLlxDBMOptvnOt2VCEAepXN5alsT/view?usp=drive_link

## What you can do in the app

| Feature | How it works |
| --- | --- |
| Search Spotify | Enter a name, choose Track, Artist, or Album, and click Search. |
| Browse results | View up to 10 results per page and move between pages using Previous and Next. |
| View a track | See the cover, track name, artists, album, and duration in minutes and seconds. |
| Explore an artist | Select an artist card to see the artist’s details in the right panel. |
| Explore an album | View its cover, release date, track count, and track list. |
| Play a track | Open the embedded Spotify player inside Salesforce or follow the track’s Spotify link. Playback availability depends on Spotify. |
| Save a favourite | Click Favourite on a track. The card shows **★ Saved** when that track is in the current user’s favourites. |
| Manage favourites | Open My Favourites to view saved tracks, open the player, or remove a track from your list. |

## How the app is organized

The Explore screen has a search bar at the top, results on the left, artist and album details on the right, and a player at the bottom. My Favourites is a separate view because it reads records saved in Salesforce.

| Component | Responsibility |
| --- | --- |
| `musicExplorer` | Parent component. Keeps the active query, search type, results, page number, and selected track. |
| `spotifySearchComp` | Collects the search text and type, then sends a `musicsearch` event to the parent. |
| `leftResultsComp` | Displays track, artist, or album cards. Sends events when the user selects a result, changes the page, or clicks Favourite. |
| `rightArtistAlbumComp` | Receives the selected artist and album IDs and coordinates the details panel. |
| `artistBaseComp` and `albumBaseComp` | Display the details for the selected artist or album. |
| `bottomMusicPlayComp` | Builds the Spotify embed URL from the selected track ID and displays the player. |
| `myFavouriteTracks` | Loads the current user’s saved tracks and handles playback selection and removal. |

I kept the search results in the parent because more than one component needs them. For example, when someone clicks **View**, the left component sends the track ID. The parent finds that track in the current results, passes the track to the player, and passes its artist and album IDs to the right panel. One click updates three parts of the screen.

## What happens when I search for a song?

Here is the flow using **Get Lucky** as an example.

1. I enter `Get Lucky`, select **Track**, and click **Search**.
2. `spotifySearchComp` sends the search text and type to `musicExplorer`.
3. The parent calls the Apex method `SpotifyService.searchTracks()` with the search text and page number.
4. Apex gets a valid access token from `SpotifyTokenService`.
5. Apex sends a GET request to Spotify through the `Spotify_API` Named Credential.
6. Spotify returns a JSON response. For a track search, the songs are inside `tracks.items`.
7. Apex maps each item into a `SpotifyTrack` and returns a `SpotifyTrackPage` containing `cards` and `hasNext`.
8. The parent passes the results to `leftResultsComp`. The component formats the duration, checks which tracks are saved, and renders the cards.

When I click **Next**, the child sends the requested page number. The parent already knows the search text and type, so it can fetch the next page of the same search. Starting a new search resets the page to 1.

## Spotify authentication and token caching

The Spotify Web API callouts run in Apex. The LWC calls Apex methods, and the Spotify app credentials stay in Salesforce’s credential configuration.

I used Spotify’s **Client Credentials** flow. On a cache miss, Apex sends this request through the `Spotify_Accounts` Named Credential:

```http
POST /api/token
Content-Type: application/x-www-form-urlencoded

grant_type=client_credentials
```

One detail I had to understand was the difference between the **grant type** and the **credentials**. `grant_type=client_credentials` tells Spotify which OAuth flow I am using. The client ID and client secret are supplied through the credential configuration. After Spotify returns an access token, Apex uses it as a Bearer token for catalog requests.

### Why I used Platform Cache

A search and an album-details request can use the same valid token. Requesting another token for every click would add an extra callout each time.

`SpotifyTokenService` looks up this Org Cache key:

```text
local.SpotifyCache1.AccessToken
```

If a token exists, the service returns it. On a cache miss, it requests a token and uses Spotify’s `expires_in` value to decide how long to cache it. The service also has a `discardRejectedToken()` method that removes a rejected token when it matches the cached value.

I verified cache reuse by running token retrieval twice in Execute Anonymous. The first run made **one token callout**. The next run found the cached token and made **zero token callouts**. The catalog search itself still makes its own API call.

## Apex services and response mapping

| Class or method | Purpose |
| --- | --- |
| `SpotifyTokenService` | Requests, caches, and retrieves the Spotify access token. |
| `SpotifyService.searchTracks()` | Searches for tracks and returns a page of track cards. |
| `SpotifyService.searchArtist()` | Searches for artists and maps their IDs, names, and images. |
| `SpotifyService.searchAlbum()` | Searches for albums and maps their cover, artist, release date, and track count. |
| `SpotifyService.getArtistDetails()` | Fetches details for the artist selected in the UI. |
| `SpotifyService.getAlbumDetails()` | Fetches the selected album and its tracks. |
| `SpotifyService.saveFavouriteTrack()` | Finds or creates the shared track record and links it to the current user. |
| `SpotifyService.getFavourites()` | Returns the current user’s saved tracks. |
| `SpotifyService.removeFavourite()` | Removes the current user’s favourite link. |

The wrapper classes helped me keep the Spotify response separate from what the UI needs. For example, the track card can read `track.imageUrl` directly because `SpotifyTrack.fromSpotify()` has already looked inside `album.images`.

One detail that mattered in both the implementation and the tests was the **shape of the response**:

| Operation | Where the data is in the Spotify response |
| --- | --- |
| Search for tracks | `tracks.items` |
| Search for artists | `artists.items` |
| Search for albums | `albums.items` |
| Get one artist by ID | The artist object is at the top level. |
| Get one album by ID | The album is at the top level. Its songs are in `tracks.items`. |
| Get one track by ID | The track object is at the top level. |

I ran into this while writing my first search test. I returned one track directly from the mock, but the service tried to read `body.get('tracks')`. That returned `null`. The fix was to wrap the track inside `tracks.items`, the same way Spotify does for a search response.

## How favourites work in Salesforce

I used two custom objects because **the track and the user’s decision to save it are two different records**.

### `Favourite_Track__c`

This object stores the shared track details. It includes the track name, Spotify track ID, artist, album, image URL, optional preview URL, and Spotify URL. The Spotify track ID identifies the song independently of its title.

### `User_Favourite__c`

This object links a Salesforce user to a `Favourite_Track__c` record. Its favourite key combines the user ID and Spotify track ID. The key is unique so the same user cannot create the same favourite twice.

For example, if two users save **Get Lucky**, both user links can point to the same track. When one user clicks **Remove**, Apex deletes that user’s link. The shared track and the other user’s favourite remain available.

The UI uses different IDs for different actions:

| Action | ID used |
| --- | --- |
| Find a Spotify track or open its player | `spotifyTrackId` |
| Remove an entry from My Favourites | `favouriteId`, the Salesforce ID of the `User_Favourite__c` record |

The favourites list uses `@wire(getFavourites)`. After a save or removal, the component calls `refreshApex()` with the stored wire result so the list and the **★ Saved** state can update.

## Playback

The player uses the selected Spotify track ID to build an embed URL:

```text
https://open.spotify.com/embed/track/{spotifyTrackId}
```

The embedded player handles playback. A track’s `previewUrl` can be empty, and the app keeps the **Open in Spotify** link available. Salesforce stores track metadata and URLs. Audio files are never downloaded or stored by the app.

## Setting up the project in another Salesforce org

1. **Create a Spotify developer app.** Get the client ID and client secret for your own app.
2. **Connect your Salesforce org.** Open the Salesforce DX project in VS Code and authorize your Developer org with Salesforce CLI.
3. **Deploy the project metadata.** Include the Apex classes, LWC bundles, custom objects and fields, and Lightning app or tab metadata present in the project.
4. **Configure the credentials.** Use the names below because the Apex callouts reference them directly. Enter your own credentials in the target org and keep secret values out of Git.
5. **Configure Platform Cache.** Create the `SpotifyCache1` partition and allocate **Org Cache** capacity. The partition name must match the one in `SpotifyTokenService`.
6. **Give the user access.** Assign access to the Lightning app and tabs, Apex classes, required custom objects and fields, and the External Credential principal used for callouts.
7. **Configure trusted URLs for the UI.** Allow the artwork host used by your Spotify responses, such as `https://i.scdn.co`, for images. Allow `https://open.spotify.com` for the embedded player.
8. **Open Music Explorer from the App Launcher.** Search for a track, open its details, save it, and confirm that it appears in My Favourites.

| Configuration | Value used in the project |
| --- | --- |
| Token Named Credential | `Spotify_Accounts` → `https://accounts.spotify.com` |
| API Named Credential | `Spotify_API` → `https://api.spotify.com` |
| Platform Cache partition | `SpotifyCache1` |
| Token cache key | `local.SpotifyCache1.AccessToken` |
| Market used in search requests | `IN` |
| Search page size | 10 |

## Testing

I used Execute Anonymous first to check the live integration, then wrote Apex tests with `HttpCalloutMock` so I could test specific responses without depending on live Spotify results.

| Test class | Scenarios covered in the test code |
| --- | --- |
| `SpotifyTokenServiceTest` | Successful token retrieval, cache reuse, rejected credentials, malformed JSON, and a missing access token. |
| `spotifySearchTest` | Search response mapping for result cards, including nested artist and album data. The details tests use a single-object response for the selected ID. |
| `SpotifyFavouriteRemovalTest` | Saving a track and linking it to the current user, removing a favourite once, handling a second removal, and keeping the shared track record. |

One useful lesson from the save test was that saving can involve a callout. When Apex needs to look up the selected track, the mock must expect `/v1/tracks/{trackId}` and return one track object. Reusing the search response here gives the service a different JSON structure.

To run the tests, select the project test classes in **Developer Console → Test → New Run**. The project has a minimum coverage target of **75%** and a goal of **90% or higher**. Final project-wide coverage still needs to be confirmed from a full test run.

## Quick demo

1. Open **Music Explorer**, search for `Daft Punk`, and select **Track**.
2. Pick a result and click **View**. Check how the right panel and bottom player both update from the same selection.
3. Click **Favourite** and open **My Favourites** to see the saved track.
4. Remove it and confirm that it disappears from the current user’s list.
5. Go back to Explore, switch the search type to **Album**, and search for `Random Access Memories`. Open the album to see its release information and track list.

## What I learned

Before this project, I had practised Apex callouts and LWC events separately. Music Explorer helped me understand where each one belongs in a complete feature. When I click **View**, a child component sends an event. When I search Spotify, Apex makes a callout. When I save a favourite, Salesforce writes records. When the favourites data changes, the component updates the card.

I also got better at narrowing down bugs. If Apex returns the correct artist cards but the page is empty, I check which array the parent passes to the child. If the mock returns HTTP 200 but a test throws a null pointer, I check the JSON structure. Those are the habits I want to carry into my next Salesforce integration project.
```
