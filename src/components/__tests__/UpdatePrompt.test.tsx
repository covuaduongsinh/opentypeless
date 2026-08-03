import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { UpdatePrompt } from '../UpdatePrompt'

const { mockCheck, mockRelaunch, mockIsAppUpdaterEnabled } = vi.hoisted(() => ({
  mockCheck: vi.fn(),
  mockRelaunch: vi.fn(),
  mockIsAppUpdaterEnabled: vi.fn(() => false),
}))

vi.mock('@tauri-apps/plugin-updater', () => ({
  check: (...args: unknown[]) => mockCheck(...args),
}))

vi.mock('@tauri-apps/plugin-process', () => ({
  relaunch: (...args: unknown[]) => mockRelaunch(...args),
}))

vi.mock('../../lib/update-policy', () => ({
  isAppUpdaterEnabled: () => mockIsAppUpdaterEnabled(),
}))

vi.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (
      key: string,
      defaultTextOrValues?: string | Record<string, string>,
      valuesArg?: Record<string, string>,
    ) => {
      const values = typeof defaultTextOrValues === 'object' ? defaultTextOrValues : valuesArg
      return (
        (
          {
            'updates.availableTitle': 'Update available',
            'updates.availableBody': `Version ${values?.version ?? ''} is ready to install.`,
            'updates.install': 'Install update',
            'updates.installing': 'Installing...',
            'updates.dismiss': 'Dismiss',
            'updates.error': 'Update failed. Please download the latest version from the website.',
          } as Record<string, string>
        )[key] ?? key
      )
    },
  }),
}))

afterEach(() => {
  cleanup()
  mockCheck.mockReset()
  mockRelaunch.mockReset()
  mockIsAppUpdaterEnabled.mockReset()
  mockIsAppUpdaterEnabled.mockReturnValue(false)
})

describe('UpdatePrompt', () => {
  it('does not check or show UI when auto-update is disabled', async () => {
    mockIsAppUpdaterEnabled.mockReturnValue(false)
    mockCheck.mockResolvedValue({
      version: '9.9.9',
      downloadAndInstall: vi.fn(),
    })

    render(<UpdatePrompt />)

    // Give effects a tick; check must never run
    await waitFor(() => {
      expect(mockCheck).not.toHaveBeenCalled()
    })
    expect(screen.queryByText('Update available')).not.toBeInTheDocument()
  })

  it('stays hidden when no update is available', async () => {
    mockIsAppUpdaterEnabled.mockReturnValue(true)
    mockCheck.mockResolvedValue(null)

    render(<UpdatePrompt />)

    await waitFor(() => expect(mockCheck).toHaveBeenCalled())
    expect(screen.queryByText('Update available')).not.toBeInTheDocument()
  })

  it('shows an available update and relaunches after installing it', async () => {
    mockIsAppUpdaterEnabled.mockReturnValue(true)
    const downloadAndInstall = vi.fn().mockResolvedValue(undefined)
    mockCheck.mockResolvedValue({
      version: '0.1.42',
      downloadAndInstall,
    })

    render(<UpdatePrompt />)

    expect(await screen.findByText('Update available')).toBeInTheDocument()
    expect(screen.getByText('Version 0.1.42 is ready to install.')).toBeInTheDocument()

    fireEvent.click(screen.getByRole('button', { name: 'Install update' }))

    await waitFor(() => {
      expect(downloadAndInstall).toHaveBeenCalled()
      expect(mockRelaunch).toHaveBeenCalled()
    })
  })

  it('shows a download fallback when install fails', async () => {
    mockIsAppUpdaterEnabled.mockReturnValue(true)
    mockCheck.mockResolvedValue({
      version: '0.1.42',
      downloadAndInstall: vi.fn().mockRejectedValue(new Error('network')),
    })

    render(<UpdatePrompt />)

    fireEvent.click(await screen.findByRole('button', { name: 'Install update' }))

    expect(
      await screen.findByText(
        'Update failed. Please download the latest version from the website.',
      ),
    ).toBeInTheDocument()
  })
})
