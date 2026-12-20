package com.magicblox.magicbloxreader.gestures.views.interfaces;

import androidx.annotation.NonNull;

import com.magicblox.magicbloxreader.gestures.animation.ViewPositionAnimator;

/**
 * Common interface for views supporting position animation.
 */
public interface AnimatorView {

    /**
     * @return {@link ViewPositionAnimator} instance to control animation from other view position.
     */
    @NonNull
    ViewPositionAnimator getPositionAnimator();

}
