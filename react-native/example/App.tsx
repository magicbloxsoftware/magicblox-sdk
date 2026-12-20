/**
 * MagicBlox starter app for React Native.
 *
 * Opens a book in the MagicBlox reader. The reader loads it through a MagicBlox
 * Worker; by default that is the Worker from /worker running on your computer
 * (start it with `./run.sh worker` in the repository root).
 */

import { useEffect, useState } from 'react';
import { Button, StatusBar, StyleSheet, Text, TextInput } from 'react-native';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import MagicBloxReader from 'react-native-magicblox-reader';

// The Worker started by `./run.sh worker`. Replace it with your deployed
// Worker (https://<your-worker>.workers.dev) when you have one.
const DEFAULT_WORKER_URL = 'http://localhost:8787';
const DEFAULT_BOOK_ID = '578';

function App() {
  const [bookId, setBookId] = useState(DEFAULT_BOOK_ID);
  const [workerUrl, setWorkerUrl] = useState(DEFAULT_WORKER_URL);
  const [status, setStatus] = useState('No book opened yet.');

  useEffect(() => {
    const pageListener = MagicBloxReader.addPageDisplayedListener(page => {
      setStatus(`Showing page ${page + 1}.`);
    });
    const closeListener = MagicBloxReader.addBookClosedListener(() => {
      setStatus(current => `Book closed. ${current}`);
    });
    return () => {
      pageListener.remove();
      closeListener.remove();
    };
  }, []);

  const openBook = () => {
    const id = Number.parseInt(bookId, 10);
    if (Number.isNaN(id) || workerUrl.trim() === '') {
      setStatus('Enter a book ID and a Worker URL.');
      return;
    }
    setStatus('Opening…');
    MagicBloxReader.open({
      bookId: id,
      workerUrl: workerUrl.trim(),
      // Send whatever your Worker checks before it hands out a session token, e.g.:
      // tokenRequestHeaders: { Authorization: `Bearer ${sessionToken}` },
    });
  };

  return (
    <SafeAreaProvider>
      <StatusBar barStyle="dark-content" />
      <SafeAreaView style={styles.screen}>
        <Text style={styles.title}>MagicBlox starter</Text>

        <Text style={styles.label}>Book ID</Text>
        <TextInput
          style={styles.input}
          value={bookId}
          onChangeText={setBookId}
          keyboardType="number-pad"
        />

        <Text style={styles.label}>Worker URL</Text>
        <TextInput
          style={styles.input}
          value={workerUrl}
          onChangeText={setWorkerUrl}
          autoCapitalize="none"
          autoCorrect={false}
          keyboardType="url"
        />

        <Button title="Open book" onPress={openBook} />

        <Text style={styles.status}>{status}</Text>
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    padding: 24,
    backgroundColor: '#ffffff',
  },
  title: {
    fontSize: 24,
    fontWeight: '600',
    marginBottom: 24,
    color: '#111111',
  },
  label: {
    fontSize: 14,
    color: '#444444',
    marginBottom: 6,
  },
  input: {
    borderWidth: 1,
    borderColor: '#cccccc',
    borderRadius: 6,
    paddingHorizontal: 12,
    paddingVertical: 10,
    marginBottom: 24,
    fontSize: 16,
    color: '#111111',
  },
  status: {
    marginTop: 24,
    fontSize: 14,
    color: '#444444',
  },
});

export default App;
