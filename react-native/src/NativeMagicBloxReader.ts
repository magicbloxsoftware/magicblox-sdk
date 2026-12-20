import type {CodegenTypes, TurboModule} from 'react-native';
import {TurboModuleRegistry} from 'react-native';

export type PageDisplayedEvent = {
  /** Zero-based index of the page (or spread, in landscape) now on screen. */
  page: CodegenTypes.Int32;
};

/**
 * The native side of the reader. App code should use the typed wrapper in
 * `index.ts` instead of this module directly.
 */
export interface Spec extends TurboModule {
  /** `options` carries the fields of `OpenOptions` from `index.ts`. */
  open(bookId: CodegenTypes.Int32, options: CodegenTypes.UnsafeObject): void;
  goToNextPage(): void;
  goToPreviousPage(): void;

  readonly onPageDisplayed: CodegenTypes.EventEmitter<PageDisplayedEvent>;
  readonly onBookClosed: CodegenTypes.EventEmitter<void>;
}

export default TurboModuleRegistry.getEnforcing<Spec>('MagicBloxReader');
