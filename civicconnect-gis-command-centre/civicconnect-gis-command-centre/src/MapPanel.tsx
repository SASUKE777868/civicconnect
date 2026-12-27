import { useMemo } from 'react';
import { CircleMarker, MapContainer, TileLayer, Tooltip, ZoomControl, useMapEvents } from 'react-leaflet';
import type { LatLngExpression } from 'leaflet';

export type MapPoint = {
  id: string;
  lat: number;
  lng: number;
  title: string;
  category: string;
  priority: 'Critical' | 'High' | 'Medium' | 'Low';
  status: string;
};

const samplePoints: MapPoint[] = [
  { id: 'CC-142', lat: 16.5065, lng: 80.6485, title: 'Road damage near main junction', category: 'Roads', priority: 'Critical', status: 'Pending' },
  { id: 'CC-141', lat: 16.5120, lng: 80.6360, title: 'Drainage overflow', category: 'Sanitation', priority: 'High', status: 'Assigned' },
  { id: 'CC-140', lat: 16.4992, lng: 80.6555, title: 'Streetlight not functioning', category: 'Electrical', priority: 'Medium', status: 'In Progress' },
  { id: 'CC-139', lat: 16.5180, lng: 80.6600, title: 'Garbage collection missed', category: 'Sanitation', priority: 'Low', status: 'Resolved' },
];

const colors: Record<MapPoint['priority'], string> = {
  Critical: '#df514a',
  High: '#ee9a35',
  Medium: '#4288ca',
  Low: '#36a579',
};

function MapClickPicker({ onPick }: { onPick: (lat: number, lng: number) => void }) {
  useMapEvents({
    click(e) {
      onPick(Number(e.latlng.lat.toFixed(6)), Number(e.latlng.lng.toFixed(6)));
    },
  });
  return null;
}

export default function MapPanel({
  large = false,
  points,
  onSelectPoint,
  onMapClick,
  draftPin,
}: {
  large?: boolean;
  points?: MapPoint[];
  onSelectPoint?: (id: string) => void;
  onMapClick?: (lat: number, lng: number) => void;
  draftPin?: { lat: number; lng: number } | null;
}) {
  const activePoints = points && points.length > 0 ? points : samplePoints;
  const center = useMemo<LatLngExpression>(
    () => (draftPin ? [draftPin.lat, draftPin.lng] : [activePoints[0].lat, activePoints[0].lng]),
    [activePoints, draftPin],
  );

  return (
    <MapContainer
      center={center}
      zoom={13}
      scrollWheelZoom={true}
      zoomControl={false}
      className={large ? 'leaflet-map map-large' : 'leaflet-map'}
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      <ZoomControl position="bottomright" />
      {onMapClick && <MapClickPicker onPick={onMapClick} />}
      {draftPin && (
        <CircleMarker
          center={[draftPin.lat, draftPin.lng] as LatLngExpression}
          radius={10}
          pathOptions={{
            color: '#5e3e20',
            weight: 3,
            fillColor: '#e6b980',
            fillOpacity: 0.95,
          }}
        >
          <Tooltip direction="top" permanent>
            <b>Selected Field Pin</b> ({draftPin.lat.toFixed(4)}, {draftPin.lng.toFixed(4)})
          </Tooltip>
        </CircleMarker>
      )}
      {activePoints.map((p) => (
        <CircleMarker
          key={p.id}
          center={[p.lat, p.lng] as LatLngExpression}
          radius={large ? 8 : 7}
          eventHandlers={onSelectPoint ? { click: () => onSelectPoint(p.id) } : undefined}
          pathOptions={{
            color: '#fff',
            weight: 2,
            fillColor: colors[p.priority],
            fillOpacity: 0.95,
          }}
        >
          <Tooltip direction="top">
            <b>
              {p.id} · {p.title}
            </b>
            <br />
            {p.category} · {p.priority}
            <br />
            {p.status}
          </Tooltip>
        </CircleMarker>
      ))}
    </MapContainer>
  );
}
