import type {EventSubscription} from 'react-native';
import NativeMagicBloxReader from './NativeMagicBloxReader';

export type OpenOptions = {
  /** The book's `nid`. */
  bookId: number;

  /**
   * Address of your MagicBlox Worker (see `/worker` in the SDK repository),
   * e.g. `https://<name>.workers.dev`. The reader gets a 30-minute session
   * token from it and loads the book through it, so no MagicBlox credentials
   * or tokens are in the app. Recommended.
   */
  workerUrl?: string;

  /**
   * A session token your app already got from the Worker's `/token` route.
   * Optional: without it the reader gets one itself.
   */
  workerToken?: string;

  /**
   * Headers sent with the reader's `/token` requests, e.g. your user's session
   * in `Authorization`, so the Worker can decide who gets a token.
   */
  tokenRequestHeaders?: Record<string, string>;

  /**
   * A MagicBlox access token you already have. The reader then calls the
   * MagicBlox API directly. Use this or `workerUrl`.
   */
  accessToken?: string;

  /**
   * Use the MagicBlox dev API. Only applies with `accessToken`; with a Worker,
   * the Worker decides which API it talks to.
   */
  devMode?: boolean;

  /** Open the book on its last page. */
  startOnLastPage?: boolean;

  /** Lock the reader to one orientation. Android only. */
  orientation?: 'portrait' | 'landscape';
};

export const MagicBloxReader = {
  /** Opens the reader full screen on top of the app. */
  open(options: OpenOptions): void {
    const {bookId, ...rest} = options;
    if (!Number.isInteger(bookId)) {
      throw new Error('MagicBloxReader.open: bookId must be a whole number');
    }
    if (!rest.workerUrl && !rest.accessToken) {
      throw new Error(
        'MagicBloxReader.open: pass either workerUrl or accessToken',
      );
    }
    NativeMagicBloxReader.open(bookId, rest);
  },

  /** Turns to the next page of the open book. */
  goToNextPage(): void {
    NativeMagicBloxReader.goToNextPage();
  },

  /** Turns to the previous page of the open book. */
  goToPreviousPage(): void {
    NativeMagicBloxReader.goToPreviousPage();
  },

  /** Called with the zero-based page index every time a page is shown. */
  addPageDisplayedListener(listener: (page: number) => void): EventSubscription {
    return NativeMagicBloxReader.onPageDisplayed(event => listener(event.page));
  },

  /** Called when the reader is closed. */
  addBookClosedListener(listener: () => void): EventSubscription {
    return NativeMagicBloxReader.onBookClosed(listener);
  },
};

export default MagicBloxReader;
