import React, { useEffect, useRef, useState } from 'react';
import { Text, View } from 'react-native';
import {
  RecordingPresets,
  requestRecordingPermissionsAsync,
  setAudioModeAsync,
  useAudioPlayer,
  useAudioPlayerStatus,
  useAudioRecorder,
  useAudioRecorderState,
} from 'expo-audio';
import { Mic, Play, Square, Trash2 } from 'lucide-react-native';
import { Button, Card } from './UI';
import { COLORS } from '../theme/tokens';

const MAX_SECONDS = 15;

interface VoiceRecorderProps {
  value: { uri: string; durationSeconds: number } | null;
  onChange: (note: { uri: string; durationSeconds: number } | null) => void;
}

export function VoiceRecorder({ value, onChange }: VoiceRecorderProps) {
  const [error, setError] = useState<string | null>(null);
  const recorder = useAudioRecorder(RecordingPresets.HIGH_QUALITY);
  const recorderState = useAudioRecorderState(recorder, 250);
  const player = useAudioPlayer(value?.uri ?? null);
  const playerStatus = useAudioPlayerStatus(player);
  const stoppingRef = useRef(false);

  const elapsedSeconds = Math.min(
    MAX_SECONDS,
    Math.round((recorderState.durationMillis || 0) / 1000)
  );

  const stopRecording = async () => {
    if (stoppingRef.current || !recorderState.isRecording) return;
    stoppingRef.current = true;
    try {
      await recorder.stop();
      await setAudioModeAsync({ allowsRecording: false, playsInSilentMode: true });
      const uri = recorder.uri;
      const durationSeconds = Math.min(
        MAX_SECONDS,
        Math.max(1, Math.round((recorderState.durationMillis || 1000) / 1000))
      );
      if (uri) {
        onChange({ uri, durationSeconds });
      }
    } catch {
      setError('Could not finalize voice recording.');
    } finally {
      stoppingRef.current = false;
    }
  };

  useEffect(() => {
    if (recorderState.isRecording && recorderState.durationMillis >= MAX_SECONDS * 1000) {
      stopRecording();
    }
  }, [recorderState.isRecording, recorderState.durationMillis]);

  const startRecording = async () => {
    setError(null);
    try {
      const perm = await requestRecordingPermissionsAsync();
      if (!perm.granted) {
        setError('Microphone permission is required to record a voice note.');
        return;
      }
      await setAudioModeAsync({
        allowsRecording: true,
        playsInSilentMode: true,
      });
      await recorder.prepareToRecordAsync();
      recorder.record({ forDuration: MAX_SECONDS });
    } catch {
      setError('Audio recording is not supported on this device/browser.');
    }
  };

  const togglePlayback = async () => {
    if (!value) return;
    try {
      if (playerStatus.playing) {
        player.pause();
      } else {
        if (playerStatus.didJustFinish || playerStatus.currentTime >= (playerStatus.duration || 0)) {
          await player.seekTo(0);
        }
        player.play();
      }
    } catch {
      setError('Unable to play voice note preview.');
    }
  };

  return (
    <Card style={{ gap: 10 }}>
      <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
        <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
          Voice Problem Note (Max 15s)
        </Text>
        <Text
          style={{
            fontSize: 12,
            fontWeight: '700',
            color: recorderState.isRecording ? COLORS.error : COLORS.taupe,
          }}
        >
          {recorderState.isRecording
            ? `${elapsedSeconds}s / ${MAX_SECONDS}s`
            : value
            ? `${value.durationSeconds}s recorded`
            : 'Optional'}
        </Text>
      </View>

      {error ? <Text style={{ fontSize: 12, color: COLORS.error }}>{error}</Text> : null}

      {recorderState.isRecording ? (
        <Button
          title={`Stop Recording (${Math.max(0, MAX_SECONDS - elapsedSeconds)}s left)`}
          variant="danger"
          onPress={stopRecording}
          icon={<Square size={15} color={COLORS.white} />}
        />
      ) : value ? (
        <View style={{ flexDirection: 'row', gap: 10 }}>
          <View style={{ flex: 1 }}>
            <Button
              title={playerStatus.playing ? 'Pause Preview' : 'Play Voice Note'}
              variant="secondary"
              onPress={togglePlayback}
              icon={
                playerStatus.playing ? (
                  <Square size={15} color={COLORS.espresso} />
                ) : (
                  <Play size={15} color={COLORS.espresso} />
                )
              }
            />
          </View>
          <Button
            title="Remove"
            variant="outline"
            onPress={() => {
              if (playerStatus.playing) player.pause();
              onChange(null);
            }}
            icon={<Trash2 size={15} color={COLORS.error} />}
          />
        </View>
      ) : (
        <Button
          title="Record 15s Voice Note"
          variant="outline"
          onPress={startRecording}
          icon={<Mic size={16} color={COLORS.terracotta} />}
        />
      )}
    </Card>
  );
}
