package com.magicblox.magicbloxreader.ui.reader

import android.content.res.Configuration
import androidx.lifecycle.LiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.data.repository.GeneralRepository
import com.magicblox.magicbloxreader.data.utils.Resource
import com.magicblox.magicbloxreader.data.utils.succeeded
import com.magicblox.magicbloxreader.utils.SingleLiveEvent
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class ReaderViewModel(private val generalRepository: GeneralRepository) : ViewModel() {

    private var orientation: Int? = null

    private val _book = MutableLiveData<Book?>(null)
    val book: LiveData<Book?> = _book

    private val _showError = SingleLiveEvent<Unit>()
    val showError: LiveData<Unit> = _showError

    private val _showLoading = MutableLiveData(false)
    val showLoading: LiveData<Boolean> = _showLoading

    private val _orientationChanged = SingleLiveEvent<Int>()
    val orientationChanged: LiveData<Int> = _orientationChanged

    fun getBook(id: Int) {
        if (_book.value == null) {
            _showLoading.value = true
            viewModelScope.launch(Dispatchers.IO) {
                handleBookResponse(generalRepository.getBook(id))
            }
        }
    }

    private suspend fun handleBookResponse(
        response: Resource<Book>
    ) = withContext(Dispatchers.Main) {
        _showLoading.value = false
        if (response.succeeded) {
            _book.value = response.data
        } else {
           _showError.value = Unit
        }
    }

    fun setOrientation(orientation: Int) {
        if (this.orientation != null && this.orientation != orientation)
            _orientationChanged.value = orientation
        this.orientation = orientation
    }
}