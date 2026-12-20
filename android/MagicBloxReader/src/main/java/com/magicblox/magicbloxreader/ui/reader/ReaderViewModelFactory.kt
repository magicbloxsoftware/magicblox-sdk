package com.magicblox.magicbloxreader.ui.reader

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.magicblox.magicbloxreader.MagicBloxReaderConfig
import com.magicblox.magicbloxreader.data.repository.GeneralRepository
import com.magicblox.magicbloxreader.data.source.remote.RemoteDataSourceImp
import com.magicblox.magicbloxreader.data.source.remote.apiServices

/**
 * Builds [ReaderViewModel] with everything it needs. This replaces the Koin
 * modules the reader used to register in the host app's global Koin instance.
 */
internal class ReaderViewModelFactory(
    private val config: MagicBloxReaderConfig
) : ViewModelProvider.Factory {

    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        val api = apiServices(config)
        return ReaderViewModel(GeneralRepository(RemoteDataSourceImp(api))) as T
    }
}
